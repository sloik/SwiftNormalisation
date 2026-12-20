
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
}
