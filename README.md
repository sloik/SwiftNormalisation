# SwiftNormalisation
Sometimes data needs to be normalised. Use those functions for that.

```swift
import SwiftNormalisation

Normalisation.scale(number: 90, minMeasure: 80, maxMeasure: 100, minScale: 0, maxScale: 100) // 50
Normalisation.scaleFrom0To1(number: 90, from: 80, to: 100) // 0.5
Normalisation.scaleFrom0To100(number: 90, measureRange: 80...100) // 50
```

## Methods

Linear scaling, extrapolated outside the measure range:

- `scale(number:minMeasure:maxMeasure:minScale:maxScale:)` — the general
  linear map between two ranges.
- `scaleFrom0To1(number:from:to:)` and
  `scaleFrom0To100(number:measureRange:)` — the common targets.

Clamped variants, which stop at the scale bounds instead of extrapolating:

```swift
Normalisation.clampedScaleFrom0To1(number: 110, from: 80, to: 100) // 1, not 1.5
```

- `clampedScale(number:minMeasure:maxMeasure:minScale:maxScale:)`,
  `clampedScaleFrom0To1(number:from:to:)` and
  `clampedScaleFrom0To100(number:measureRange:)`.

Other normalisations:

- `zScore(number:mean:standardDeviation:)` — standard score: how many
  standard deviations a value lies from the mean.
- `sigmoid(number:)` — logistic sigmoid into `(0, 1)`, a soft clamp that
  keeps ordering outside the range of interest.
- `logarithmicScale(number:minMeasure:maxMeasure:minScale:maxScale:)` —
  equal ratios map to equal steps, for quantities spanning orders of
  magnitude.

Whole collections:

```swift
Normalisation.minMaxNormalised([10, 20, 30, 60]) // [0, 0.2, 0.4, 1]
Normalisation.zScoreNormalised([2, 4, 4, 4, 5, 5, 7, 9]) // mean 0, sd 1
```

- `minMaxNormalised(_:)` — smallest element to `0`, largest to `1`.
- `zScoreNormalised(_:)` — each element's standard score relative to the
  collection's own mean and population standard deviation.

## Contract

- Linear mapping: the measure bounds map exactly to the scale bounds, and a
  number between the measure bounds lands between the scale bounds.
- Bounds may be reversed in either range; a reversed range reverses the
  direction of the mapping.
- **No clamping** in `scale` and its helpers. A number outside the measure
  range is extrapolated linearly beyond the corresponding scale bound
  (e.g. `110` on `80...100` scaled to `0...100` gives `150`, not `100`).
  Use the `clampedScale` variants when the result must stay in range.
- Degenerate scale range (`minScale == maxScale`): the result is that
  constant value for every input.
- Degenerate measure range (`minMeasure == maxMeasure`, including a
  single-point `ClosedRange` such as `5...5`): the result is `NaN` for every
  input — there is no interval to normalise over. (Earlier versions returned
  `NaN` or `±inf` depending on the input's position relative to the point.)
  Clamping never turns that `NaN` into a bound.
- `zScore` with a standard deviation that is not positive is `NaN`.
- `logarithmicScale` needs a positive number and positive measure bounds;
  anything else is `NaN`.
- Collection methods return `[]` for `[]`. A constant collection has no
  interval (min-max) or no spread (z-score), so every element is `NaN`;
  a non-finite element makes every element `NaN`.
- Non-finite inputs otherwise propagate following IEEE-754 arithmetic,
  except where a method defines otherwise (`sigmoid` saturates at `0`/`1`,
  clamped variants clamp infinities to the bounds).
