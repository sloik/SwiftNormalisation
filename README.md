# SwiftNormalisation

[![Merge or commit](https://github.com/sloik/SwiftNormalisation/actions/workflows/swift.yml/badge.svg)](https://github.com/sloik/SwiftNormalisation/actions/workflows/swift.yml)
[![Linux build and test](https://github.com/sloik/SwiftNormalisation/actions/workflows/linux.yml/badge.svg)](https://github.com/sloik/SwiftNormalisation/actions/workflows/linux.yml)
[![Swift versions](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2Fsloik%2FSwiftNormalisation%2Fbadge%3Ftype%3Dswift-versions)](https://swiftpackageindex.com/sloik/SwiftNormalisation)
[![Platforms](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2Fsloik%2FSwiftNormalisation%2Fbadge%3Ftype%3Dplatforms)](https://swiftpackageindex.com/sloik/SwiftNormalisation)

Sometimes data needs to be normalised. Use those functions for that.

One small, dependency-free Swift enum — `Normalisation` — with the
normalisations that keep coming up in practice: linear scaling between
ranges (extrapolating or clamped), z-scores, soft clamps (sigmoid, tanh,
softsign, arctan), logarithmic scaling, robust/winsorised/rank/quantile
normalisation, L1/L2/max-abs/decimal scaling, softmax, Box-Cox and
Yeo-Johnson power transforms, batch/layer normalisation, fitted
scalers, streaming statistics, grouped/matrix normalisation and
configurable variants (parameters, `NaN` policies, execution), shaped
and piecewise scales, cyclic wrapping (angles/hue), distribution
functions (normal CDF/probit, empirical CDF, quantile mapping),
histogram equalisation, audio peak/RMS levels, sparsemax and the
group/instance/RMS ML norms. Every
method has an explicit, tested contract for the awkward inputs (degenerate ranges, infinities, `NaN`), so nothing
silently clamps, divides by zero, or invents a value.

**Documentation:** [worked examples](docs/EXAMPLES.md) ·
[benchmarks: memory vs time](docs/BENCHMARKS.md) ·
[agent guide: precise contracts](docs/AGENT-GUIDE.md) ·
[full API index](docs/API-INDEX.md)

```swift
import SwiftNormalisation

Normalisation.scale(number: 90, minMeasure: 80, maxMeasure: 100, minScale: 0, maxScale: 100) // 50
Normalisation.scaleFrom0To1(number: 90, from: 80, to: 100) // 0.5
Normalisation.scaleFrom0To100(number: 90, measureRange: 80...100) // 50
```

## Which method do I want?

| Situation | Method | Result |
| --- | --- | --- |
| Map a value from one range to another | `scale` | Linear; extrapolates outside the range |
| Same, but the result must stay in range (progress bars, opacity) | `clampedScale` | Linear; stops at the bounds |
| "How unusual is this value?" against a known mean/spread | `zScore` | Standard deviations from the mean |
| Squash any real number into `(0, 1)`, keeping order | `sigmoid` | Soft clamp, never quite 0 or 1 |
| Values spanning orders of magnitude (1…1000, file sizes, frequencies) | `logarithmicScale` | Equal ratios → equal steps |
| Normalise a whole dataset to `0...1` | `minMaxNormalised` | Smallest → 0, largest → 1 |
| Normalise a dataset to mean 0, sd 1 (ML features, comparisons) | `zScoreNormalised` | Standard scores of the elements |
| Outliers would squash everything else | `robustNormalised` / `winsorisedMinMaxNormalised` | Median/IQR centre, or capped tails then 0...1 |
| Only the ordering matters | `rankNormalised` / `quantileNormalisedToUniform` | Average ranks in 0...1 |
| Reshape a distribution to normal | `quantileNormalisedToNormal` | Ranks through the inverse normal CDF |
| A direction, not a magnitude | `l2Normalised` / `unitVector` | Unit vector |
| Weights that sum to 1 | `l1Normalised` / `softmax` | Shares, or exponentially weighted shares |
| Keep sign and zero, bound by 1 | `maxAbsNormalised` / `decimalScaled` | Into [-1, 1], or below 1 by a power of ten |
| Straighten a skewed distribution | `boxCoxNormalised` / `yeoJohnsonNormalised` | Power transform (Yeo-Johnson allows ≤ 0) |
| ML rows / feature columns | `layerNormalised` / `batchNormalised` | Per-row / per-column mean-variance norm |
| A large dataset (≳ 100k elements), fast | `parallel…` variants | Same contracts, computed across threads |
| Memory is the constraint, or data streams | `…InPlace` / `MemoryStrategy` / `StreamingNormaliser` | Zero extra, chunk-bounded, or constant memory — see below |
| Fit on training data, apply to new data | `MinMaxScaler` / `StandardScaler` / `RobustScaler` / `MaxAbsScaler` | Training statistics, with `inverseTransform` |
| Data arrives as a stream | `OnlineStatistics` / `ExponentialMovingAverage` / `StreamingQuantile` | Constant memory, mergeable shards |
| Each group/column separately | `minMaxNormalisedByGroup` / `…Columns` | Per-group statistics, order preserved |
| Missing values in the data | `nanPolicy: .ignore / .imputeMean / .imputeMedian` | Explicit, never silent |
| Animation/easing progress, colour ramps | `smoothstep` / `gammaScale` / `piecewiseLinearScale` | Shaped 0...1, multi-stop mapping |
| Angles, hue, phase (cyclic) | `normalisedAngleDegrees` / `signedAngleDegrees` / `cyclicDifference` | Wrapped to [0, 360) or [-180, 180) |
| Probability of a value / percentile → z | `normalCDF` / `probit` / `empiricalCDF` | Cumulative probability and back |
| Match another distribution's shape | `quantileMapped(toReference:)` / `QuantileScaler` | Same ranks, reference values |
| Image contrast | `histogramEqualised` / `contrastStretched` | Levels spread by rank / percentile stretch |
| Audio levels | `peakNormalised` / `rmsNormalised(_:targetRMS:)` | Headroom peak, or loudness RMS |
| Sparse probabilities | `sparsemax` / `probabilityNormalised` | Exact zeros; weights summing to 1 |
| Transformer/vision norms | `rmsNormalisedRows` / `groupNormalised` / `instanceNormalised` | No centring / per group / per channel |
| Rebase a series (index numbers) | `indexed` | Base element reads 100 |

```mermaid
flowchart TD
    A[What are you normalising?] --> B{A whole collection?}
    B -- yes --> C{Need mean 0, sd 1?}
    C -- yes --> D[zScoreNormalised]
    C -- no --> E[minMaxNormalised]
    B -- no, one value --> F{Known range?}
    F -- yes --> G{Orders of magnitude?}
    G -- yes --> H[logarithmicScale]
    G -- no --> I{Must stay in range?}
    I -- yes --> J[clampedScale]
    I -- no --> K[scale]
    F -- no --> L{Known mean and sd?}
    L -- yes --> M[zScore]
    L -- no --> N[sigmoid]
```

## Linear scaling: `scale` and `clampedScale`

`scale` is the general linear map between two ranges:

```
                             x - minMeasure
(maxScale - minScale) * ----------------------- + minScale
                       maxMeasure - minMeasure
```

It does **not** clamp: a value outside the measure range extrapolates
linearly past the corresponding scale bound. `clampedScale` is the same
map, but the result stops at the bounds. Pick deliberately — the
difference only shows up for out-of-range inputs, which is exactly when
it matters:

![scale extrapolates past the bounds, clampedScale stops at them](docs/assets/linear-vs-clamped.svg)

| Input (range `80...100` → `0...100`) | `scale` | `clampedScale` |
| ---: | ---: | ---: |
| 60 | -100 | 0 |
| 80 | 0 | 0 |
| 90 | 50 | 50 |
| 100 | 100 | 100 |
| 110 | 150 | 100 |

```swift
// Exam score on a 80...100 rubric, shown as a percentage —
// a score above the rubric honestly reads above 100.
Normalisation.scaleFrom0To100(number: 110, measureRange: 80...100) // 150

// Download progress for a bar that must never overfill.
Normalisation.clampedScaleFrom0To1(number: 110, from: 80, to: 100) // 1, not 1.5
```

Convenience forms for the common targets, each in both flavours:

- `scaleFrom0To1(number:from:to:)` / `clampedScaleFrom0To1(number:from:to:)`
- `scaleFrom0To100(number:measureRange:)` /
  `clampedScaleFrom0To100(number:measureRange:)`

Bounds may be reversed in either range; a reversed range reverses the
direction of the mapping (and the clamped ends swap with them):

```swift
// Fade out as the scroll offset grows from 0 to 40.
Normalisation.scale(number: 10, minMeasure: 0, maxMeasure: 40, minScale: 1, maxScale: 0) // 0.75
Normalisation.scale(number: 40, minMeasure: 0, maxMeasure: 40, minScale: 1, maxScale: 0) // 0
```

## Z-score and sigmoid

`zScore(number:mean:standardDeviation:)` answers "how many standard
deviations from the mean?" — `0` at the mean, unbounded in both
directions. `sigmoid(number:)` is the logistic function
`1 / (1 + exp(-x))`: a soft clamp into the open interval `(0, 1)` that
keeps ordering information far outside the range of interest, where a
hard clamp would flatten everything to the bound.

![sigmoid S-curve soft-clamping into (0, 1), above the unbounded zScore line](docs/assets/sigmoid-zscore.svg)

```swift
// Height 185 cm against a population mean of 170 cm, sd 7 cm.
Normalisation.zScore(number: 185, mean: 170, standardDeviation: 7) // ≈ 2.14

Normalisation.sigmoid(number: 0)  // 0.5
Normalisation.sigmoid(number: 2)  // ≈ 0.881
Normalisation.sigmoid(number: -2) // ≈ 0.119
```

| Input | -6 | -2 | 0 | 2 | 6 |
| --- | ---: | ---: | ---: | ---: | ---: |
| `sigmoid` | 0.002 | 0.119 | 0.5 | 0.881 | 0.998 |

## Logarithmic scaling

`logarithmicScale` maps equal *ratios* to equal *steps*. On a linear
scale from 1 to 1000, everything below 100 is squeezed into the first
tenth; on a logarithmic scale, 1→10, 10→100 and 100→1000 each get a
third of the range. Use it for quantities that span orders of magnitude:
file sizes, frequencies, concentrations, population counts.

![logarithmicScale gives each order of magnitude an equal share of the range](docs/assets/logarithmic-vs-linear.svg)

```swift
Normalisation.logarithmicScale(number: 10, minMeasure: 1, maxMeasure: 1000, minScale: 0, maxScale: 1)  // ≈ 0.333
Normalisation.logarithmicScale(number: 100, minMeasure: 1, maxMeasure: 1000, minScale: 0, maxScale: 1) // ≈ 0.667
```

## Shaped and piecewise scales

Progress is rarely linear. `smoothstep`/`smootherstep` ease in and out
(zero slope at the ends), `gammaScale` spends the range near one end,
and `piecewiseLinearScale` maps through arbitrary stops — colour ramps,
calibration curves, multi-segment gauges:

![linear, smoothstep, gamma and piecewise shaped scales](docs/assets/shaped-scales.svg)

```swift
Normalisation.smoothstep(number: 5, from: 0, to: 10)        // 0.5, flat at both ends
Normalisation.gammaScale(number: 5, from: 0, to: 10, gamma: 2.2) // ≈ 0.217
Normalisation.piecewiseLinearScale(number: 15,
    stops: [(0, 0), (10, 100), (20, 120)])                  // 110
Normalisation.scaleToMinus1To1(number: 15, from: 10, to: 20) // 0
```

## Cyclic quantities: angles, hue, phase

Angles do not extrapolate, they wrap. `normalisedAngleDegrees` lands in
`[0, 360)`, `signedAngleDegrees` in `[-180, 180)`, and
`cyclicDifference` gives the shortest signed turn:

![angle wrapping to [0, 360) and signed [-180, 180)](docs/assets/wrapped-angle.svg)

```swift
Normalisation.normalisedAngleDegrees(370)   // 10
Normalisation.signedAngleDegrees(270)       // -90
Normalisation.cyclicDifference(from: 350, to: 10, period: 360) // +20, not -340
Normalisation.wrapped(number: 1.25, period: 1)                 // 0.25 (phase/hue)
```

## Whole collections

```swift
Normalisation.minMaxNormalised([10, 20, 30, 60]) // [0, 0.2, 0.4, 1]
Normalisation.zScoreNormalised([2, 4, 4, 4, 5, 5, 7, 9])
// [-1.5, -0.5, -0.5, -0.5, 0, 0, 1, 2] — mean 0, population sd 1
```

![minMaxNormalised and zScoreNormalised applied to [10, 20, 30, 60]](docs/assets/collections.svg)

`minMaxNormalised` preserves the shape of the data and pins the extremes
to `0` and `1` — one outlier compresses everything else (note how `30`
lands at only `0.4` above). `zScoreNormalised` centres on the mean
instead, so values below average go negative and the outlier stands out
as a large positive score. It uses the population standard deviation
(dividing by `n`), and the result has mean `0` and population sd `1`.

## Outliers, ranks and distributions

`robustNormalised` centres on the median and scales by the interquartile
range, so one extreme value cannot compress the rest. `winsorised` caps
the tails at chosen quantiles; `winsorisedMinMaxNormalised` then maps to
`0...1`. `rankNormalised` (average ranks, ties shared) keeps only the
ordering, and the quantile transforms map ranks to a uniform or a
standard-normal shape:

![min-max compresses the bulk under an outlier; robust and winsorised keep its spread](docs/assets/robust-outlier.svg)

```swift
Normalisation.robustNormalised([1, 2, 3, 4, 5])            // [-1, -0.5, 0, 0.5, 1]
Normalisation.winsorised([0, 10, 20, 30, 100],
                         lowerQuantile: 0, upperQuantile: 0.75) // [0, 10, 20, 30, 30]
Normalisation.rankNormalised([30, 10, 20, 20])             // [1, 0, 0.5, 0.5]
Normalisation.quantileNormalisedToNormal([10, 20, 30])     // ≈ [-0.967, 0, 0.967]
Normalisation.quantile([1, 2, 3, 4], probability: 0.5)     // 2.5 (median)
```

Ranks forget magnitudes entirely — `100` is just "the largest":

![rank and quantile-to-normal reshaping of a skewed collection](docs/assets/rank-quantile-shape.svg)

### Distribution functions and matching

`normalCDF` turns a value into a cumulative probability, `probit` turns
a percentile back into a z-score, `empiricalCDF` does the same against
samples, and `quantileMapped` gives data another distribution's shape
(histogram matching). `QuantileScaler` fits that mapping once:

![normal CDF, empirical CDF steps and the probit point](docs/assets/distribution-mapping.svg)

```swift
Normalisation.normalCDF(number: 1.96)                 // ≈ 0.975
Normalisation.probit(probability: 0.975)              // ≈ 1.96
Normalisation.empiricalCDF([1, 2, 3, 4], at: 2.5)     // 0.5
Normalisation.quantileMapped([10, 20, 30], toReference: [0, 100])
// ≈ [16.7, 50, 83.3] — same ranks, reference shape
let quantileScaler = QuantileScaler(fitting: training)!
quantileScaler.transform(25)                          // uniform 0...1 by rank
quantileScaler.transformToNormal(25)                  // normal score
```

### Images and audio

![histogram equalisation spreading a dark image over all levels](docs/assets/histogram-equalisation.svg)

```swift
Normalisation.histogramEqualised(pixels)              // levels 0...255 by rank
Normalisation.contrastStretched(pixels)               // 2%/98% percentile stretch
Normalisation.peakNormalised(samples, targetPeak: 0.89) // headroom
Normalisation.rmsNormalised(samples, targetRMS: 0.5)    // loudness
```

![peak vs RMS audio level normalisation](docs/assets/audio-levels.svg)

## Soft clamps, vectors and softmax

Besides `sigmoid`, there are `tanh` and `softsign` into `(-1, 1)` and
`arctanNormalised` into `(0, 1)` — same idea, different approach to the
bounds. For vectors: `l1Normalised` (absolute values sum to 1),
`l2Normalised`/`unitVector` (length 1), `maxAbsNormalised` (into
`[-1, 1]`, sign and zero preserved) and `decimalScaled` (below 1 by a
power of ten). `softmax` turns scores into positive weights summing to
1; `logSoftmax` is its numerically direct logarithm.

![tanh, softsign, arctanNormalised and sigmoid soft clamps compared](docs/assets/soft-clamps.svg)

```swift
Normalisation.tanh(number: 1)                 // ≈ 0.762
Normalisation.softsign(number: 1)             // 0.5
Normalisation.arctanNormalised(number: 1)     // 0.75
Normalisation.l1Normalised([3, -1])           // [0.75, -0.25]
Normalisation.l2Normalised([3, 4])            // [0.6, 0.8]
Normalisation.maxAbsNormalised([-250, 50])    // [-1, 0.2]
Normalisation.decimalScaled([-250, 50])       // [-0.25, 0.05]
Normalisation.softmax([1, 2, 3])              // ≈ [0.090, 0.245, 0.665]
Normalisation.sparsemax([2, 0, 0])            // [1, 0, 0] — exact zeros
Normalisation.probabilityNormalised([1, 3])   // [0.25, 0.75]
Normalisation.signedLog1p(number: -9)         // ≈ -2.303, sign kept
Normalisation.indexed([50, 75, 25])           // [100, 150, 50] rebased
```

Temperature is the softmax knob — low sharpens towards argmax, high
flattens towards uniform; `sparsemax` goes further and zeroes the tail:

![softmax at three temperatures and sparsemax](docs/assets/softmax-temperature.svg)

## Power transforms and ML norms

`boxCox` (positive values) and `yeoJohnson` (any finite values) pull in
a long tail; `lambda: 0` is the logarithmic member of each family.
`layerNormalised` normalises each row by its own mean/variance,
`batchNormalised` each column across rows — both with `epsilon`,
`gamma` and `beta`, and constant rows/columns map to `beta`, not `NaN`.

![Box-Cox and Yeo-Johnson power transforms pulling in a right tail](docs/assets/power-transforms.svg)

```swift
Normalisation.boxCoxNormalised([1, 4, 9], lambda: 0.5)   // [0, 2, 4]
Normalisation.yeoJohnson(number: -3, lambda: 2)          // ≈ -1.386
Normalisation.layerNormalised([[1, 3], [3, 5]], epsilon: 0) // [[-1, 1], [-1, 1]]
Normalisation.batchNormalised([[1, 3], [3, 5]], epsilon: 0) // [[-1, -1], [1, 1]]
Normalisation.rmsNormalisedRows([[3, 4]], epsilon: 0)       // ≈ [[0.849, 1.131]] RMSNorm
Normalisation.groupNormalised([[1, 3, 10, 20]], groups: 2, epsilon: 0) // [[-1, 1, -1, 1]]
Normalisation.instanceNormalised(rows)                      // per channel
Normalisation.clippedZScoreNormalised(values, limit: 3)     // outliers capped at ±3 sd
```

## Configuration and variants

Most methods take the knob that practice actually turns:

![sigmoid with different steepness and centre](docs/assets/configured-sigmoid.svg)

```swift
// Steeper/shifted sigmoid; temperature sharpens or flattens softmax.
Normalisation.sigmoid(number: 6, steepness: 3, center: 5)   // ≈ 0.953
Normalisation.softmax([1, 2, 3], temperature: 0.5)          // sharper than temperature 1
Normalisation.softmax([1, 2, 3], temperature: 2)            // flatter

// Population (default) or sample standard deviation.
Normalisation.zScoreNormalised(values, dispersion: .sample)

// Robust scale from any quantiles, or median/MAD instead of median/IQR.
Normalisation.robustNormalised(values, lowerQuantile: 0.1, upperQuantile: 0.9)
Normalisation.madNormalised(values)

// Let the data choose the power-transform lambda (profile likelihood).
let (transformed, lambda) = Normalisation.boxCoxAutoNormalised(positiveValues)
let (alsoTransformed, yjLambda) = Normalisation.yeoJohnsonAutoNormalised(values)
```

Statistics helpers (`mean`, `median`, `variance`, `standardDeviation`,
`interquartileRange`, `medianAbsoluteDeviation`, `trimmedMean`,
`midrange`) are public, and the remaining textbook variants are here
too: `lpNormalised(_:p:)` for any `p` (`.infinity` is max-abs),
`rmsNormalised`, `meanCentred`, `paretoScaled`, `vastScaled`,
`rangeScaled` and `signedPower`.

### Missing values

Collection methods propagate `NaN` by default — one missing value
poisons the statistics, honestly. When that is not what you want, say
so explicitly; infinities still poison every policy:

```swift
Normalisation.minMaxNormalised([0, 5, .nan, 10], nanPolicy: .ignore)       // [0, 0.5, nan, 1]
Normalisation.minMaxNormalised([0, 5, .nan, 10], nanPolicy: .imputeMean)   // [0, 0.5, 0.5, 1]
Normalisation.minMaxNormalised([0, 5, .nan, 10], nanPolicy: .imputeMedian) // [0, 0.5, 0.5, 1]
Normalisation.imputed([1, .nan, 3], policy: .imputeMean)                   // [1, 2, 3]
```

![NaN policies: ignore, impute, propagate](docs/assets/nan-policy.svg)

### Fit once, transform many times

Fitted scalers remember the training statistics and apply them to new
data (extrapolating, like `scale`), with an inverse. Fitting degenerate
data fails with `nil` instead of inventing statistics:

```swift
let scaler = MinMaxScaler(fitting: [80, 100])!   // also StandardScaler,
scaler.transform(90)                             // RobustScaler, MaxAbsScaler
scaler.transform(110)                            // 1.5 — honestly above range
scaler.inverseTransform(0.5)                     // 90
```

![fitted scaler extrapolating honestly beyond the training range](docs/assets/fitted-scaler.svg)

### Streaming, groups and matrices

```swift
var stats = OnlineStatistics()          // Welford: count/mean/variance/
stats.update([2, 4, 4, 4, 5, 5, 7, 9])  // min/max in constant memory;
stats.zScore(9)                         // 2 — shards merge with merged(with:)

var ema = ExponentialMovingAverage(alpha: 0.5)!
ema.update(10); ema.update(20)          // 15

var median = StreamingQuantile(probability: 0.5)!  // P² algorithm,
for value in stream { median.update(value) }       // no stored samples
median.estimate

// Per group, per row, per column — order preserved.
Normalisation.minMaxNormalisedByGroup([0, 10, 100, 200], by: ["a", "a", "b", "b"]) // [0, 1, 0, 1]
Normalisation.zScoreNormalisedColumns([[1, 10], [3, 20]])                          // [[-1, -1], [1, 1]]
Normalisation.normaliseRows(rows, using: Normalisation.robustNormalised)
```

![exponential moving average following a stream](docs/assets/streaming-ema.svg)

Per-column normalisation is what makes features on wildly different
scales (age vs income) comparable — each column gets its own statistics:

![per-column min-max normalisation heatmap](docs/assets/groups-columns.svg)

### Inverses, in-place, Float/SIMD, execution

`inverseScale`, `inverseZScore`, `logit`/`inverseSigmoid`,
`inverseBoxCox`, `inverseYeoJohnson`, `inverseSoftsign` and
`inverseTanh` undo their transforms. In-place variants
(`minMaxNormaliseInPlace(&values)`, `zScore…`, `robust…`, `l1…`,
`l2…`, `softmaxInPlace`, `sigmoidInPlace`) reuse the caller's buffer
with no output allocation — see "Memory or processing?" below for
the full memory/processing menu.
`Float` variants carry a `Float` suffix (`scaleFloat`, `sigmoidFloat`,
`minMaxNormalisedFloat`, `softmaxFloat`, …) so existing `Double` call
sites never become ambiguous, and `scale`/`sigmoid` also accept
`SIMD4<Double>`. Execution is configurable where it matters:

```swift
Normalisation.sigmoid(bigDataset, execution: .parallel(workers: 8, threshold: 50_000))
Normalisation.minMaxNormalised(values, execution: .serial)
```

## Memory or processing?

Normalising is two passes (statistics, then transform), so the real
choice is how much memory those passes may use. Every variant below
keeps the same contracts (constant/non-finite → all `NaN`, zero vector
stays zero, empty → empty); they differ only in allocation:

| Variant | Extra bytes/element | Live total (`Double`) | Passes / notes |
| --- | ---: | ---: | --- |
| Allocating (`minMaxNormalised`, …) | 8 (output) | 16 B/elem | Input untouched |
| In-place (`minMaxNormaliseInPlace(&values, execution:)`, z-score, L1/L2, softmax, sigmoid) | **0** | 8 B/elem | Overwrites your buffer; statistics first, then transform, serial or parallel chunked |
| In-place robust | 8 (sorted scratch, freed on return) | 16 B/elem | Quantiles need a sorted copy — the one exception |
| Streaming/chunked (`memory: .streaming(chunkSize:)`, `forEachChunk`, `transformChunksInPlace`, `ChunkedTransformer`) | one chunk (`8 × chunkSize` bytes total) | output + chunk | Working set independent of `n`; reusable buffer allocates once |
| `StreamingNormaliser` (fit chunks, transform chunks) | **O(1)** statistics + your chunk | chunk only | For data that never fits in memory at all |
| Fused (`fusedZScoreSigmoid`, `fusedMinMaxSigmoid`, `fusedZScoreTanh/Clamped`, generic `fused…(then:)`) | 8 allocating, **0** in-place | 16 / 8 B/elem | Normalise + follow-up in one transform pass, no intermediate array (staged is 24 B/elem live) |
| Native `Float` (`…FloatNative`, `…FloatInPlace`) | 4 allocating, **0** in-place | 8 / 4 B/elem | Computed in `Float` throughout (the older `…Float` methods compute in `Double`) |
| SIMD (`scale`/`sigmoid` on `SIMD8<Float>`/`SIMD4<Float>`, `linearTransformSIMDInPlace`) | 0 in-place | 8 / 4 B/elem | Same bytes, wider lanes |
| Parallel (`execution: .parallel(workers:threshold:)`) | O(workers) partials | unchanged | Below `threshold` it runs serially; chunked reductions may differ in the last bits |

```swift
// Zero extra allocation, parallel above your threshold.
Normalisation.minMaxNormaliseInPlace(&values,
    execution: .parallel(workers: 8, threshold: 50_000))
Normalisation.zScoreNormaliseInPlace(&values, execution: .serial)

// Say the memory strategy explicitly.
let a = Normalisation.minMaxNormalised(values, memory: .allocating)
let b = Normalisation.zScoreNormalised(values,
    memory: .streaming(chunkSize: 65_536), execution: .parallel())

// Data that arrives in chunks: fit in constant memory, transform
// each later chunk in place through a reusable buffer.
var normaliser = StreamingNormaliser()
for chunk in incomingChunks { normaliser.fit(chunk) }
var transformer = ChunkedTransformer(chunkSize: 65_536)!
for chunk in moreChunks {
    let done = transformer.process(chunk) { buffer in
        normaliser.transformZScoreInPlace(&buffer)
    }
    consume(done) // slice of the reusable buffer; copy to keep
}

// One pass instead of normalise-then-map (no intermediate array).
Normalisation.fusedZScoreSigmoidInPlace(&values)
Normalisation.fusedZScoreClamped(values, limit: 3)

// Half the bytes, computed in Float.
Normalisation.minMaxNormaliseFloatInPlace(&floatValues)
let squashed = Normalisation.sigmoidFloatNative(floatValues)
```

![Extra memory vs time at 10M elements](docs/assets/bench-memory-vs-time.svg)

![Time vs collection size](docs/assets/bench-time-vs-size.svg)

![Speedup vs collection size](docs/assets/bench-speedup.svg)

![Method cost at 1M elements](docs/assets/bench-method-cost.svg)

Full measured comparison — methodology, tables for every method at
1k…10M elements, and how to reproduce: [docs/BENCHMARKS.md](docs/BENCHMARKS.md).

Measured with `tools/benchmark/main.swift` (best of several runs,
release build, 4-core Linux VM, Swift 6.2; in-place rows reset the
buffer outside the timed region, so they measure the transform on an
already-resident buffer, while allocating rows include the output
allocation — ratios are the point, not absolute values):

| Elements | Method | Allocating | In-place serial | In-place parallel |
| ---: | --- | ---: | ---: | ---: |
| 1 000 000 | min-max | 1.4 ms | 1.3 ms | 0.42 ms |
| 1 000 000 | z-score | 1.8 ms | 0.72 ms | 0.32 ms |
| 10 000 000 | min-max | 57 ms | 14 ms | 5.4 ms |
| 10 000 000 | z-score | 61 ms | 7.8 ms | 5.0 ms |

At 10M elements: streaming min-max in 64k chunks costs the same
57 ms as allocating (the output array dominates), while transforming
pre-fitted chunks through a reusable buffer takes 18 ms with a
512 KiB working set. Fusing pays where an intermediate would:
staged `sigmoid(zScoreNormalised)` is 296 ms, `fusedZScoreSigmoid`
263 ms, fused in-place 215 ms. Native `Float` min-max is 38 ms vs
57 ms for `Double` (half the bandwidth), but native `Float` sigmoid
is *slower* on this platform (322 ms vs 241 ms — scalar `expf` does
not vectorise here), so `Float` buys memory first and speed only for
the linear methods.

## Performance: large collections, many threads

Normalising a collection is two streaming passes (statistics, then the
transform), so the serial methods are built for that: one pass for the
bounds/mean/variance with multiple accumulators, a reciprocal instead of
a division per element, and an output array that is written once without
being zero-filled first. That alone is several times faster than the
obvious `map` version.

For large inputs the parallel variants split the work into chunks
(several per worker, for load balancing) and run them with
`DispatchQueue.concurrentPerform`:

```swift
let normalised = Normalisation.parallelZScoreNormalised(bigDataset)
let squashed = Normalisation.parallelSigmoid(bigDataset, workers: 8)
```

- Parallel variants exist wherever the work is elementwise or a chunked
  reduction: min-max, z-score, sigmoid/tanh/softsign/arctan, robust,
  winsorised min-max, L1/L2, max-abs, decimal, softmax/log-softmax,
  Box-Cox, Yeo-Johnson and layer normalisation. Elementwise and
  exact-bound variants return **exactly** the serial results; chunked
  sum reductions (z-score, L1/L2, softmax) can differ in the last bits.
  Rank/quantile transforms sort, so they stay serial.
- `workers: 0` (the default) uses the number of active processors.
- Below `Normalisation.parallelThreshold` (16 384 elements) the parallel
  methods quietly use the serial path — dispatch would cost more than
  the work.
- The same edge-case contract applies, including the fallback to
  Welford's algorithm when chunk sums overflow at extreme magnitudes
  (`[1e308, 1e308]` stays `NaN`, not infinity).

Measured with `tools/benchmark/main.swift` (best of several runs, release
build, 4-core Linux VM, Swift 6.2 — your numbers will differ, the ratios
are the point):

| Elements | Method | Serial | Parallel |
| ---: | --- | ---: | ---: |
| 1 000 000 | min-max | 1.5 ms | 0.43 ms |
| 1 000 000 | z-score | 1.8 ms | 0.39 ms |
| 1 000 000 | sigmoid | 19 ms | 4.3 ms |
| 10 000 000 | min-max | 62 ms | 21 ms |
| 10 000 000 | z-score | 64 ms | 20 ms |
| 10 000 000 | sigmoid | 234 ms | 114 ms |

At 10M elements the linear methods run into memory bandwidth, so the
speedup saturates around 3×; sigmoid is `exp`-bound and keeps scaling
with cores. Reproduce with:

```sh
swiftc -O -o /tmp/normalisation-benchmark \
    Sources/SwiftNormalisation/*.swift \
    tools/benchmark/main.swift
/tmp/normalisation-benchmark
```

## Contract

The edge cases are defined, documented in the code, and covered by tests
— not left to whatever the arithmetic happens to do:

| Case | `scale` family | `clampedScale` family |
| --- | --- | --- |
| Input inside the measure range | Between the scale bounds; bounds map exactly | Same |
| Input outside the measure range | Extrapolated linearly | Stops at the nearer bound |
| Degenerate scale range (`minScale == maxScale`) | That constant, for every input | Same |
| Degenerate measure range (`minMeasure == maxMeasure`, incl. `5...5`) | `NaN` — no interval to normalise over | `NaN` (clamping never turns it into a bound) |
| Infinite input | `±inf` by extrapolation | Clamped to the corresponding bound |
| `NaN` input | `NaN` | `NaN` |

And for the other methods:

- `zScore` with a standard deviation that is not positive (`0`,
  negative, `NaN`) is `NaN` for every input, including the mean itself.
  An infinite standard deviation gives `0` for finite inputs.
- `sigmoid` saturates: `sigmoid(+inf)` is `1`, `sigmoid(-inf)` is `0`,
  `sigmoid(NaN)` is `NaN`. It is computed in a numerically stable form,
  so large magnitudes do not overflow.
- `logarithmicScale` needs a positive number and positive measure
  bounds; anything else (or a degenerate measure range) is `NaN`. A
  degenerate scale range still gives that constant. The result is not
  clamped, and does not depend on the logarithm base.
- Piecewise stops must be finite with strictly increasing inputs;
  `gammaScale` needs positive finite gamma; wrapping needs a positive
  finite period and a finite number. `probit` is defined only on the
  open interval `(0, 1)`. `probabilityNormalised` rejects negative or
  all-zero weights; `sparsemax` always sums to 1 with exact zeros.
  Peak/RMS targets must be positive and finite; the zero signal stays
  zero. `indexed` needs a non-zero finite base element.
- Robust normalisation needs a positive IQR; winsorising needs
  `0 <= lowerQuantile <= upperQuantile <= 1`; rank/quantile ties share
  average ranks, a constant collection ranks `0.5` (uniform) / `0`
  (normal). L1/L2/max-abs/decimal keep the zero vector at zero; softmax
  of a constant collection is uniform. Box-Cox needs positive values,
  Yeo-Johnson any finite values; batch/layer need rectangular finite
  rows and finite `epsilon >= 0`, `gamma`, `beta`, else same-shaped
  `NaN`s. Invalid collection inputs otherwise give all-`NaN` results.
- Collection methods return `[]` for `[]`. A constant collection has no
  interval (min-max) or no spread (z-score), so every element is `NaN`;
  a non-finite element makes every element `NaN`, because the range /
  spread of the collection is then not finite.
- Non-finite inputs otherwise propagate following IEEE-754 arithmetic,
  except where a method defines otherwise (above).

## Installation

Swift Package Manager — add the package and depend on the
`SwiftNormalisation` library product:

```swift
dependencies: [
    .package(url: "https://github.com/sloik/SwiftNormalisation", from: "1.2.0"),
],
targets: [
    .target(
        name: "YourTarget",
        dependencies: [
            .product(name: "SwiftNormalisation", package: "SwiftNormalisation"),
        ]
    ),
]
```

The library itself has no dependencies and no platform restriction in
`Package.swift`; it builds and its tests pass on Linux as well as on
Apple platforms (the test-only snapshot-testing dependency is not part
of the library).

## Development

```sh
swift build
swift test
```

The charts in this README are generated from the same formulas the
library implements, so they cannot drift from the code:

```sh
python3 tools/generate_readme_charts.py
```

A TLA+ model of the linear scaling contract lives in `formal/`.

## License

Unlicense — public domain, see [LICENSE](LICENSE).

More: [SwiftUI/Combine examples](docs/SWIFTUI-EXAMPLES.md) · [Playgrounds](Playgrounds/README.md) · [Concurrency](docs/CONCURRENCY.md) · [API stability](docs/API-STABILITY.md) · [DocC hosting](docs/DOCC-HOSTING.md) · [Swift Package Index](docs/SWIFT-PACKAGE-INDEX.md) · [Proposed CI](docs/ci/README.md) · [Contributing](CONTRIBUTING.md)
