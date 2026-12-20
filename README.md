# SwiftNormalisation
Sometimes data needs to be normalised. Use those functions for that.

```swift
import SwiftNormalisation

Normalisation.scale(number: 90, minMeasure: 80, maxMeasure: 100, minScale: 0, maxScale: 100) // 50
Normalisation.scaleFrom0To1(number: 90, from: 80, to: 100) // 0.5
Normalisation.scaleFrom0To100(number: 90, measureRange: 80...100) // 50
```

## Contract

- Linear mapping: the measure bounds map exactly to the scale bounds, and a
  number between the measure bounds lands between the scale bounds.
- Bounds may be reversed in either range; a reversed range reverses the
  direction of the mapping.
- **No clamping.** A number outside the measure range is extrapolated
  linearly beyond the corresponding scale bound (e.g. `110` on `80...100`
  scaled to `0...100` gives `150`, not `100`).
- Degenerate scale range (`minScale == maxScale`): the result is that
  constant value for every input.
- Degenerate measure range (`minMeasure == maxMeasure`, including a
  single-point `ClosedRange` such as `5...5`): the result is `NaN` for every
  input — there is no interval to normalise over. (Earlier versions returned
  `NaN` or `±inf` depending on the input's position relative to the point.)
- Non-finite inputs otherwise propagate following IEEE-754 arithmetic.
