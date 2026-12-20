# Changelog

## Unreleased

### Added
- Community/release plumbing: `.spi.yml` for Swift Package Index
  (documentation targets, Linux build) with README badges and
  listing instructions, DocC hosting guide + proposed GitHub Pages
  workflow, Playgrounds walkthrough, API stability baseline +
  check (`tools/check_api_stability.py`), benchmark baseline +
  regression comparison (`tools/compare_benchmarks.py`), proposed
  build-matrix CI, privacy manifest (`PrivacyInfo.xcprivacy`, no
  tracking, no collected data, no required-reason APIs),
  CONTRIBUTING and issue/PR templates, social-preview text
  (no logo).

## 1.2.0 — 2026-12-20

### Added
- Property-based and fuzz tests (seeded, reproducible), DocC catalog,
  SwiftUI/Combine examples, concurrency audit (`docs/CONCURRENCY.md`),
  coverage script, and proposed Linux/benchmark/coverage CI in
  `docs/ci/` (owner installs into `.github/workflows/`).

- Rich documentation: worked examples (docs/EXAMPLES.md), measured
  memory-vs-time benchmarks with generated charts and tables
  (docs/BENCHMARKS.md), precise agent contracts (docs/AGENT-GUIDE.md,
  AGENTS.md), a generated full API index (docs/API-INDEX.md), and
  documentation example/property tests pinning every quoted number.
- Fixed: `QuantileScaler` decoded with empty/non-finite training
  values returns `NaN` instead of trapping; `OnlineStatistics.merged`
  keeps `ignoredCount` from both sides.

- Memory-aware variants (`MemoryAwareNormalisations.swift`): the
  caller chooses memory vs processing. True in-place min-max,
  z-score, robust (sorted scratch, documented), L1/L2, softmax and
  sigmoid with an `execution:` parameter (zero extra allocation;
  the existing no-execution in-place forms now delegate to the
  serial true versions instead of allocating). `MemoryStrategy`
  (`.allocating` / `.streaming(chunkSize:)`) on min-max/z-score,
  `forEachChunk` / `transformChunksInPlace`, a constant-memory
  `StreamingNormaliser` (fit chunks, transform chunks allocating or
  in place) and a reusable-buffer `ChunkedTransformer`. Fused
  one-pass variants (`fusedMinMaxSigmoid`, `fusedZScoreSigmoid`,
  `fusedZScoreTanh`, `fusedZScoreClamped`, generic `fused…(then:)`,
  allocating and in-place). Native `Float` min-max/z-score/sigmoid/
  softmax computed in `Float` (allocating and in-place), and SIMD
  `scale`/`sigmoid` for `SIMD8<Float>`/`SIMD4<Float>` plus
  `linearTransformSIMDInPlace` for `Double`/`Float`. Same contracts
  throughout: constant/non-finite → all `NaN`, zero vector stays
  zero, empty → empty.
- Benchmark rows for in-place, streaming/chunked, fused-vs-staged
  and native-`Float`; README "Memory or processing?" section with
  bytes-per-element table and measured numbers.

## 1.1.0 — 2026-12-20

Everything since `1.0.0` (2023): a large API expansion, with the
edge-case contract clarified and fixed (below).

### Changed

- Degenerate measure range (`minMeasure == maxMeasure`) now always
  gives `NaN`, instead of `NaN`/`±inf` depending on the input position.
  A degenerate scale range gives that constant. Extrapolation and
  reversed ranges are documented and tested.

### Added

- Clamped scaling, z-score, sigmoid and logarithmic scaling.
- Collection normalisation: min-max, z-score, robust (median/IQR, MAD),
  winsorised, rank/quantile (uniform and normal), L1/L2/unit vector,
  max-abs, decimal, softmax/log-softmax/sparsemax, probability weights.
- Soft clamps: tanh, softsign, arctan; signed log1p/square root/power.
- Power transforms: Box-Cox and Yeo-Johnson, with profile-likelihood
  lambda estimation and inverses.
- ML norms: layer, batch, instance, group and RMS (RMSNorm), clipped
  z-scores.
- Shaped/piecewise scales: smoothstep, smootherstep, gamma, multi-stop
  piecewise-linear, bipolar `-1...1`.
- Cyclic wrapping for angles/hue/phase, shortest cyclic difference.
- Distribution functions: normal CDF, probit, empirical CDF, quantile
  mapping to a reference, histogram equalisation, contrast stretch.
- Audio peak/RMS level normalisation; series rebasing (`indexed`).
- Configuration: sigmoid steepness/centre, softmax temperature,
  population/sample dispersion, robust quantiles, `NaN` policies,
  serial/parallel execution, in-place variants, `Float`/`SIMD4` forms.
- Fitted scalers with inverses (`MinMaxScaler`, `StandardScaler`,
  `RobustScaler`, `MaxAbsScaler`, `QuantileScaler`), all `Codable`.
- Streaming: `OnlineStatistics` (mergeable), exponential moving
  average, P² streaming quantile.
- Grouped, per-row and per-column normalisation.
- Parallel variants with measured benchmarks; serial paths optimised
  (single-pass statistics, reciprocal, no zero-filled output).
- Visual README: 19 generated charts, decision table, worked examples.
  Builds and tests pass on Linux as well as Apple platforms.

## 1.0.0 — 2023-02-14

Linear scaling between ranges (`scale`, `scaleFrom0To1`,
`scaleFrom0To100`).
