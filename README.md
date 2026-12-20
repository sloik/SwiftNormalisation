# SwiftNormalisation

[![Merge or commit](https://github.com/sloik/SwiftNormalisation/actions/workflows/swift.yml/badge.svg)](https://github.com/sloik/SwiftNormalisation/actions/workflows/swift.yml)

Sometimes data needs to be normalised. Use those functions for that.

One small, dependency-free Swift enum — `Normalisation` — with the
normalisations that keep coming up in practice: linear scaling between
ranges (extrapolating or clamped), z-scores, the logistic sigmoid,
logarithmic scaling, and whole-collection min-max / z-score
normalisation. Every method has an explicit, tested contract for the
awkward inputs (degenerate ranges, infinities, `NaN`), so nothing
silently clamps, divides by zero, or invents a value.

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
| A large dataset (≳ 100k elements), fast | `parallelMinMaxNormalised` / `parallelZScoreNormalised` / `parallelSigmoid` | Same results, computed across threads |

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

- `parallelMinMaxNormalised` and `parallelSigmoid` return **exactly**
  the serial results, element for element — bounds are exact and each
  element is independent. `parallelZScoreNormalised` reduces per chunk,
  so it can differ from serial in the last bits (deterministic for a
  fixed worker count).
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
    Sources/SwiftNormalisation/SwiftNormalisation.swift \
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
    .package(url: "https://github.com/sloik/SwiftNormalisation", from: "1.0.0"),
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
