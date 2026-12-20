
import Foundation

/// Sometimes data needs to be normalised. Use those functions for that.
public enum Normalisation {

    /// Scales value in `measure range` to a value in `scale range`.
    ///
    /// Linear transformation of a random variable:
    /// ```
    ///                                x - minMeasure
    ///  (maxScale - minScale) * ----------------------- + minScale
    ///                          maxMeasure - minMeasure
    ///  ```
    ///
    /// The measure and scale bounds may each be given in either order; a
    /// reversed range reverses the direction of the mapping. The result is
    /// **not clamped**: a `number` outside the measure range is extrapolated
    /// linearly beyond the corresponding scale bound. For a `number` between
    /// the measure bounds (inclusive), the result lies between the scale
    /// bounds (inclusive), and the measure bounds map exactly to the scale
    /// bounds.
    ///
    /// Degenerate ranges are defined explicitly:
    /// - if `minScale == maxScale`, the result is that constant scale value,
    ///   for every `number` and measure range;
    /// - otherwise, if `minMeasure == maxMeasure`, there is no interval to
    ///   normalise over and the result is `NaN`, for every `number`.
    ///
    /// Non-finite inputs otherwise propagate through the formula following
    /// IEEE-754 arithmetic.
    ///
    /// - Parameters:
    ///   - number: Value that should be scaled.
    ///   - minMeasure: One bound of the measure range.
    ///   - maxMeasure: The other bound of the measure range.
    ///   - minScale: Scale value that `minMeasure` maps to.
    ///   - maxScale: Scale value that `maxMeasure` maps to.
    /// - Returns: Normalised/scaled value, extrapolated when `number` lies
    ///   outside the measure range; see the degenerate-range rules above.
    public static func scale(
        number: Double,
        minMeasure: Double,
        maxMeasure: Double,
        minScale: Double,
        maxScale: Double
    ) -> Double {
        guard minScale != maxScale else { return minScale }
        guard minMeasure != maxMeasure else { return .nan }
        return (maxScale - minScale) * ( (number - minMeasure) / (maxMeasure - minMeasure) ) + minScale
    }

    /// Scales `number` from the measure range `min...max` to `0...1`.
    ///
    /// The bounds may be reversed. The result is not clamped: values outside
    /// the measure range extrapolate below `0` or above `1`. If `min == max`,
    /// the result is `NaN`.
    ///
    /// - Parameters:
    ///   - number: Value that is scaled.
    ///   - min: Measure bound that maps to `0`.
    ///   - max: Measure bound that maps to `1`.
    /// - Returns: Scaled value, or `NaN` for a degenerate measure range.
    public static func scaleFrom0To1(
        number: Double,
        from min: Double,
        to max: Double
    ) -> Double {
       scale(number: number, minMeasure: min, maxMeasure: max, minScale: 0, maxScale: 1)
    }

    /// Scales `number` from `measureRange` to `0...100`.
    ///
    /// The result is not clamped: values outside `measureRange` extrapolate
    /// below `0` or above `100`. If `measureRange` is a single point
    /// (`lowerBound == upperBound`), the result is `NaN`.
    ///
    /// - Parameters:
    ///   - number: Value that is scaled.
    ///   - measureRange: Range of possible values; `number` may lie outside
    ///     it, in which case the result is extrapolated.
    /// - Returns: Scaled value, or `NaN` for a single-point measure range.
    public static func scaleFrom0To100(
        number: Double,
        measureRange: ClosedRange<Double>
    ) -> Double {
        scale(
            number: number,
            minMeasure: measureRange.lowerBound,
            maxMeasure: measureRange.upperBound,
            minScale: 0,
            maxScale: 100
        )
    }

    /// Like ``scale(number:minMeasure:maxMeasure:minScale:maxScale:)``, but
    /// the result is clamped to the scale range instead of extrapolated.
    ///
    /// A `number` below the measure range gives the scale bound it maps
    /// towards, and a `number` above it gives the other bound, whichever
    /// order the bounds are given in. The degenerate-range rules of `scale`
    /// still apply: a degenerate scale range gives that constant, and a
    /// degenerate measure range gives `NaN` (clamping never turns `NaN`
    /// into a bound). Infinite inputs clamp to the corresponding bound.
    public static func clampedScale(
        number: Double,
        minMeasure: Double,
        maxMeasure: Double,
        minScale: Double,
        maxScale: Double
    ) -> Double {
        let scaled = scale(
            number: number,
            minMeasure: minMeasure,
            maxMeasure: maxMeasure,
            minScale: minScale,
            maxScale: maxScale
        )
        guard !scaled.isNaN else { return .nan }
        return min(max(scaled, Swift.min(minScale, maxScale)), Swift.max(minScale, maxScale))
    }

    /// Scales `number` from the measure range `min...max` to `0...1`,
    /// clamping values outside the measure range to `0` or `1`.
    ///
    /// The bounds may be reversed, in which case the clamped ends swap with
    /// them. If `min == max`, the result is `NaN`.
    public static func clampedScaleFrom0To1(
        number: Double,
        from min: Double,
        to max: Double
    ) -> Double {
        clampedScale(number: number, minMeasure: min, maxMeasure: max, minScale: 0, maxScale: 1)
    }

    /// Scales `number` from `measureRange` to `0...100`, clamping values
    /// outside `measureRange` to `0` or `100`.
    ///
    /// If `measureRange` is a single point, the result is `NaN`.
    public static func clampedScaleFrom0To100(
        number: Double,
        measureRange: ClosedRange<Double>
    ) -> Double {
        clampedScale(
            number: number,
            minMeasure: measureRange.lowerBound,
            maxMeasure: measureRange.upperBound,
            minScale: 0,
            maxScale: 100
        )
    }

    /// Standard score: how many standard deviations `number` lies from
    /// `mean`, `(number - mean) / standardDeviation`.
    ///
    /// The result is `0` at the mean, positive above it and negative below
    /// it, and is not bounded. A `standardDeviation` that is not positive
    /// (`0`, negative or `NaN`) has no meaningful scale, so the result is
    /// `NaN` for every `number` — including `number == mean`. An infinite
    /// standard deviation gives `0` for finite inputs.
    public static func zScore(
        number: Double,
        mean: Double,
        standardDeviation: Double
    ) -> Double {
        guard standardDeviation > 0 else { return .nan }
        return (number - mean) / standardDeviation
    }

    /// Logistic sigmoid, `1 / (1 + exp(-number))`, mapping any real
    /// `number` into the open interval `(0, 1)`.
    ///
    /// `sigmoid(0)` is `0.5`; large positive inputs approach `1` and large
    /// negative inputs approach `0`, without overflowing: `sigmoid` of
    /// `+infinity` is `1` and of `-infinity` is `0`. `NaN` gives `NaN`.
    /// Useful as a soft clamp when a hard bound would lose ordering
    /// information outside the range of interest.
    public static func sigmoid(number: Double) -> Double {
        if number >= 0 {
            return 1 / (1 + exp(-number))
        } else {
            let e = exp(number)
            return e / (1 + e)
        }
    }

    /// Scales `number` logarithmically: equal ratios in the measure range
    /// map to equal steps in the scale range.
    ///
    /// Equivalent to ``scale(number:minMeasure:maxMeasure:minScale:maxScale:)``
    /// applied to the natural logarithms of `number` and the measure
    /// bounds (the result does not depend on the logarithm base). The
    /// measure bounds may be reversed. The result is not clamped.
    ///
    /// Logarithms need positive inputs: if `number`, `minMeasure` or
    /// `maxMeasure` is not positive, or the measure range is degenerate,
    /// the result is `NaN`. A degenerate scale range still gives that
    /// constant, as in `scale`.
    public static func logarithmicScale(
        number: Double,
        minMeasure: Double,
        maxMeasure: Double,
        minScale: Double,
        maxScale: Double
    ) -> Double {
        guard minScale != maxScale else { return minScale }
        guard number > 0, minMeasure > 0, maxMeasure > 0, minMeasure != maxMeasure else {
            return .nan
        }
        return scale(
            number: log(number),
            minMeasure: log(minMeasure),
            maxMeasure: log(maxMeasure),
            minScale: minScale,
            maxScale: maxScale
        )
    }

    /// Min-max normalises a collection into `0...1`: the smallest element
    /// maps to `0`, the largest to `1`, the rest linearly in between.
    ///
    /// An empty collection gives an empty result. If every element is the
    /// same there is no interval to normalise over, so every element maps
    /// to `NaN` — the same degenerate-range rule as ``scaleFrom0To1``.
    /// If any element is not finite, every element maps to `NaN`, because
    /// the range of the collection is then not a finite interval.
    public static func minMaxNormalised(_ values: [Double]) -> [Double] {
        guard values.allSatisfy(\.isFinite),
              let lowest = values.min(),
              let highest = values.max(),
              lowest < highest
        else { return values.map { _ in .nan } }
        return values.map { scaleFrom0To1(number: $0, from: lowest, to: highest) }
    }

    /// Z-score normalises a collection: each element becomes its standard
    /// score relative to the collection's own mean and (population)
    /// standard deviation.
    ///
    /// The result has mean `0` and population standard deviation `1`. An
    /// empty collection gives an empty result. If every element is the
    /// same the standard deviation is `0`, so every element maps to `NaN`.
    /// If any element is not finite, every element maps to `NaN`.
    public static func zScoreNormalised(_ values: [Double]) -> [Double] {
        guard !values.isEmpty, values.allSatisfy(\.isFinite) else {
            return values.map { _ in .nan }
        }
        // Welford's algorithm: numerically stable mean and variance in one
        // pass, without summing squares of large values.
        var count = 0.0
        var mean = 0.0
        var sumOfSquaredDifferences = 0.0
        for value in values {
            count += 1
            let delta = value - mean
            mean += delta / count
            sumOfSquaredDifferences += delta * (value - mean)
        }
        let standardDeviation = (sumOfSquaredDifferences / count).squareRoot()
        return values.map {
            zScore(number: $0, mean: mean, standardDeviation: standardDeviation)
        }
    }
}
