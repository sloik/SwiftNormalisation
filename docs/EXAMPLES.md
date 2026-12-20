# Worked examples

Real situations, the method that fits, and the numbers it produces.
Every value below is asserted in
`Tests/SwiftNormalisationTests/DocumentationExamplesTests.swift`, so
this page cannot drift from the code. Choosing a method:
[README](../README.md). Exact contracts: [AGENT-GUIDE.md](AGENT-GUIDE.md).

## A score above the rubric

An exam marked 80…100, shown as a percentage. A score of 110 should
honestly read 150 — unless it feeds a progress bar, which must never
overfill:

```swift
Normalisation.scaleFrom0To100(number: 110, measureRange: 80...100) // 150
Normalisation.clampedScaleFrom0To1(number: 110, from: 80, to: 100) // 1
```

![scale extrapolates, clampedScale stops](assets/linear-vs-clamped.svg)

## Scroll fade with reversed bounds

Header opacity goes 1 → 0 over the first 200 points of scroll.
Reversed scale bounds are fine; `smoothstep` eases the ends:

```swift
Normalisation.clampedScale(number: 50, minMeasure: 0, maxMeasure: 200,
                           minScale: 1, maxScale: 0) // 0.75
Normalisation.smoothstep(number: 100, from: 0, to: 200) // 0.5
```

![Shaped scales](assets/shaped-scales.svg)

## "How unusual is this temperature?"

31 °C in a room averaging 22 °C (sd 3) is a z-score of 3; squashed
through a sigmoid it reads as a 0.95 "too hot" confidence:

```swift
Normalisation.zScore(number: 31, mean: 22, standardDeviation: 3) // 3
Normalisation.sigmoid(number: 3) // 0.9526
```

![Sigmoid and z-score](assets/sigmoid-zscore.svg)

## File sizes span orders of magnitude

On a log scale equal ratios take equal steps — 10, 100, 1000 land at
0, 0.5, 1:

```swift
Normalisation.logarithmicScale(number: 100, minMeasure: 10,
                               maxMeasure: 1000, minScale: 0, maxScale: 1) // 0.5
```

![Logarithmic vs linear](assets/logarithmic-vs-linear.svg)

## One outlier squashes min-max

Salaries `[40, 45, 50, 55, 60, 500]` (thousands): min-max reads 60k
as "almost the minimum" (< 0.05) because of the 500k outlier.
Median/IQR (`robustNormalised`) keeps the ordinary spread readable
(60k > 0.5):

```swift
Normalisation.minMaxNormalised(salaries)  // 60 -> below 0.05
Normalisation.robustNormalised(salaries)  // 60 -> above 0.5
```

![Robust scaling with an outlier](assets/robust-outlier.svg)

## Weights, probabilities, exact zeros

```swift
Normalisation.probabilityNormalised([1, 1, 2]) // [0.25, 0.25, 0.5]
Normalisation.sparsemax([2, 1, -1])            // third element exactly 0
Normalisation.softmax([2, 1, -1])              // never exactly 0
```

![Softmax temperature](assets/softmax-temperature.svg)

## Audio levels and index numbers

```swift
Normalisation.peakNormalised([0.25, -0.5, 0.1], targetPeak: 1) // [0.5, -1, 0.2]
Normalisation.indexed([200, 220, 180]) // [100, 110, 90]
```

![Audio levels](assets/audio-levels.svg)

## Angles wrap

```swift
Normalisation.normalisedAngleDegrees(370) // 10
Normalisation.signedAngleDegrees(350)     // -10
Normalisation.cyclicDifference(from: 350, to: 10, period: 360) // 20
```

![Wrapped angles](assets/wrapped-angle.svg)

## Fit on training data, apply to new data

A fitted scaler remembers the training range; new values may land
outside 0…1, and the inverse brings them back:

```swift
let scaler = MinMaxScaler(fitting: [10, 20, 30])!
scaler.transform(40)        // 1.5
scaler.inverseTransform(1.5) // 40
```

![Fitted scaler](assets/fitted-scaler.svg)

## Missing values are a policy, not an accident

```swift
let data = [0.0, 10, .nan, 20]
Normalisation.minMaxNormalised(data, nanPolicy: .ignore)
// [0, 0.5, nan, 1] — statistics skip the gap, the gap stays visible
Normalisation.minMaxNormalised(data, nanPolicy: .imputeMedian)
// [0, 0.5, 0.5, 1]
```

![NaN policies](assets/nan-policy.svg)

## Streaming: constant memory, same answer

Fit chunk by chunk, transform chunk by chunk — the result matches
the batch computation, but the working set never grows:

```swift
var streaming = StreamingNormaliser()
Normalisation.forEachChunk(data, chunkSize: 1024) { streaming.fit(chunk: $0) }
streaming.transformMinMax(data) // == Normalisation.minMaxNormalised(data)
```

![Streaming and EMA](assets/streaming-ema.svg)

## Memory or speed? Measure, then choose

At 10M elements on the benchmark machine, in-place parallel min-max
uses zero extra memory and runs ~9x faster than serial allocating;
streaming trades some time for a constant working set. Full
comparison, methodology and tables: [BENCHMARKS.md](BENCHMARKS.md).

![Extra memory vs time at 10M elements](assets/bench-memory-vs-time.svg)
![Time vs collection size](assets/bench-time-vs-size.svg)
![Speedup vs collection size](assets/bench-speedup.svg)
![Method cost at 1M elements](assets/bench-method-cost.svg)
