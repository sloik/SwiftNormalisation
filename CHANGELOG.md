# Changelog

## Unreleased (proposed 2.0.0)

Everything since `1.0.0` (2023). A major bump is proposed because the
edge-case contract changed behaviour (below) alongside a large API
expansion; if that change is treated as a bug fix, `1.1.0` also fits.

### Changed (breaking)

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
