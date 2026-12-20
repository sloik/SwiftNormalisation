# Agent guide: precise contracts

For AI agents (and exacting humans) calling this library. Human-first
tour: [README](../README.md). Worked examples:
[EXAMPLES.md](EXAMPLES.md). Every public signature:
[API-INDEX.md](API-INDEX.md) (generated from source — grep it instead
of guessing). Measured costs: [BENCHMARKS.md](BENCHMARKS.md).

## House rules (apply unless a family below says otherwise)

1. **Nothing throws, nothing traps.** Invalid input yields `NaN`
   (scalar), an all-`NaN` array of the same shape (collection/matrix),
   `nil` (failable fitted/streaming initialisers), or a silent no-op
   (chunk helpers with non-positive chunk size).
2. **Empty in, empty out:** `[] -> []` almost everywhere, even with
   otherwise-invalid parameters.
3. **Any non-finite element poisons collection methods** (all `NaN`),
   except elementwise maps (sigmoid/tanh/softsign/arctan), explicit
   `NaNPolicy` variants, and streaming fits (which ignore and count
   non-finite values).
4. **Constant/singleton data:** spread-based methods (min-max,
   z-score, robust, MAD, Pareto, range) return all `NaN`;
   norm/level methods (L1/L2/Lp/max-abs/decimal/RMS/peak) keep a zero
   vector zero; rank-uniform gives `0.5`s, rank-normal `0`s, softmax
   uniform, winsorised/mean-centred unchanged.
5. **Population dispersion** (`/n`) is the default (z-score,
   layer/batch/group, `variance`); sample (`/(n-1)`) only via
   `Dispersion.sample`.
6. **Quantiles** are type-7 linear interpolation; ties share average
   ranks; `rankNormalised` maps `(rank - 1) / (n - 1)`, while
   quantile-to-normal/mapping use plotting positions `(rank - 0.5) / n`.
7. **Exactness is mathematical, not bitwise.** Reciprocal-multiply
   transforms can land ~1 ulp off exact endpoints/sums (min-max
   maximum `1`, softmax sum `1`, z-score mean `0`). Assert with
   accuracy, not equality, except where tests pin exact values.
8. API is concrete `[Double]` (plus `[Float]`/SIMD forms). No async.
   Closures are not `@Sendable`; captured-state thread safety is the
   caller's problem.

## Decision rules

- **Extrapolate or clamp?** `scale` extrapolates past the bounds;
  `clampedScale` stops at them. Degenerate measure range -> `NaN`
  for both; degenerate scale range -> that constant for every input.
- **Outliers?** `robustNormalised` (median/IQR), `madNormalised`, or
  `winsorisedMinMaxNormalised` instead of min-max/z-score.
- **Only order matters?** `rankNormalised` /
  `quantileNormalisedToNormal`. Sorting cost O(n log n) — see
  benchmarks before using on huge data repeatedly.
- **Train/apply split?** Fit a scaler (`MinMaxScaler`,
  `StandardScaler`, `RobustScaler`, `MaxAbsScaler`,
  `QuantileScaler`) once; `transform` extrapolates for new data
  (except `QuantileScaler`, which clamps to plotting positions).
  Constant training data fails MinMax/Standard/Robust fits, fits
  Quantile, and fits MaxAbs with scale 1.
- **Missing values?** Only min-max/z-score/robust have `nanPolicy:`
  variants (`.propagate` default, `.ignore`, `.imputeMean`,
  `.imputeMedian`). Infinite elements always yield all `NaN` there.
- **Memory ladder:** allocating (`minMaxNormalised`, +8 B/elem) ->
  in-place (`minMaxNormaliseInPlace`, +0 if the buffer is uniquely
  referenced — Swift copy-on-write can silently copy a shared
  buffer) -> fused (`fusedZScoreSigmoid`, one pass, no intermediate)
  -> streaming (`StreamingNormaliser` + `ChunkedTransformer`,
  constant working memory). `MemoryStrategy.streaming` still returns
  a full result array; only its working memory is chunk-bounded.
- **Parallel:** `parallel…` variants and `Execution.parallel` engage
  at >= 16 384 elements (`parallelThreshold`); below that they are
  serial. Bitwise-equal to serial: min-max, elementwise, robust,
  winsorised-min-max, max-abs, decimal, Box-Cox/Yeo-Johnson, layer.
  Last bits may differ (chunked sums, deterministic per worker
  count): z-score, L1/L2, softmax/log-softmax.
  `parallelLayerNormalised` ignores its `workers` argument.
- **Float:** `…Float` forms compute in `Double` and round back;
  `…FloatNative` computes in `Float` (4 B/elem). Measure before
  assuming Float is faster — see BENCHMARKS.md.

## Family contracts and costs

| Family | Time | Extra memory | Notes |
| --- | --- | --- | --- |
| Scalar scales/clamps/scores | O(1) | O(1) | `piecewiseLinearScale` scans stops O(k) per call |
| Statistics (`mean`, `median`, …) | O(n)–O(n log n) | O(1)–O(n) | median/quantile/trimmed sort; IQR sorts twice; MAD ~3 sorts |
| Linear collection scans | O(n) | output 8 B/elem | min-max, z-score, L1/L2, max-abs, decimal, mean-centred |
| Transcendental | O(n), exp-bound | output | sigmoid/softmax/tanh; parallel scales well |
| Sorting family | O(n log n) | sorted copy + output | robust, rank, quantile, winsorise, sparsemax |
| Power transforms | O(n); auto-lambda O(50n) | output (+ churn for lambda search) | Box-Cox needs > 0; Yeo-Johnson allows <= 0 |
| Matrix norms | O(R·C) | nested output | layer/batch reject ragged rows (same-shaped NaN); RMS-rows/group accept some ragged shapes; `epsilon: 0` + constant row -> `NaN`, not `beta` |
| Fitted scalers | fit O(n)–O(n log n), transform O(n) | O(1), Quantile O(n) | `QuantileScaler.transform` scans O(n) per value; inverse re-sorts per call |
| Streaming | O(1) per update | O(1) | Welford/EMA/P²; non-finite ignored and counted |

## Known sharp edges (documented, not hidden)

- **Decoded scalers:** `Codable` decoding bypasses failable inits.
  `QuantileScaler` with empty/non-finite training values now returns
  `NaN` instead of trapping; other decoded invariants (inverted
  bounds, zero scale) are the caller's to validate.
- **Extreme magnitudes:** handling is uneven. Z-score has a Welford
  fallback and norm methods prescale, but min-max range
  (`[-1e308, 1e308]`), plain `mean`/`variance`, matrix statistics
  and quantile interpolation can overflow to `inf`/`NaN`. Subnormal
  magnitudes (~1e-320) break decimal/max-abs/L1/L2 factor maths.
- **Endpoint conventions differ:** `logit` endpoints give `±inf`;
  `probit` and `inverseSoftsign`/`inverseTanh` endpoints give `NaN`.
  `clippedZScoreNormalised(limit: .infinity)` works;
  `fusedZScoreClamped` requires a finite limit.
- **Auto-lambda on constant data** returns an arbitrary in-range
  lambda instead of `NaN`.
- **Threshold semantics** differ slightly between in-place, fused
  and allocating `Execution.parallel` paths; negative `workers`/
  `threshold` are silently reinterpreted, never rejected.
- **Streaming scalar vs chunk transforms:** scalar extrapolates
  infinities; chunk form returns all `NaN` if any element is
  non-finite. Fitting ignores non-finite values.
- Overload clusters to disambiguate by labels: `sigmoid` (6 forms),
  `rmsNormalised` (vector / target-RMS / rows), `minMaxNormalised`
  and `zScoreNormalised` (plain / policy / execution / memory /
  parallel / in-place). Aliases: `unitVector`,
  `quantileNormalisedToUniform`, `logistic`, `inverseSigmoid`,
  `instanceNormalised`, `contrastStretched` (different defaults).

## Verifying your integration

Every example in [EXAMPLES.md](EXAMPLES.md) is asserted in
`Tests/SwiftNormalisationTests/DocumentationExamplesTests.swift`;
property tests (monotonicity, inverse round-trips, parallel/in-place/
streaming equivalence) live beside it. Run `swift test`. On Linux,
Swift 6.2 builds and tests the package; the library itself has no
dependencies and no platform restriction.
