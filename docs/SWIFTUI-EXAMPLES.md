# SwiftUI / Combine examples

> Snippets for Apple platforms; the library itself is platform-free
> and builds on Linux. Not compiled in CI here.

## Scroll fade (clamped, reversed)

```swift
import SwiftUI
import SwiftNormalisation

struct FadingHeader: View {
    var offset: Double
    var body: some View {
        Text("Title")
            .opacity(Normalisation.clampedScale(number: offset,
                minMeasure: 0, maxMeasure: 120, minScale: 1, maxScale: 0))
    }
}
```

## Progress ring from a score

```swift
let fraction = Normalisation.clampedScaleFrom0To1(number: score, from: 0, to: maxScore)
Circle().trim(from: 0, to: fraction)
```

## Combine: normalise a sensor stream with a fitted scaler

```swift
import Combine
let scaler = StandardScaler(fitting: calibrationSamples)
let normalised = sensorPublisher.map { scaler.transform([$0])[0] }
```

## Live chart data (robust against one outlier)

```swift
let values = Normalisation.robustNormalised(readings)
```
