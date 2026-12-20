
import Foundation
#if canImport(Dispatch)
import Dispatch
#endif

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
    ///
    /// One pass for the bounds, one for the transform, no intermediate
    /// allocations; the output array is written without being zero-filled
    /// first. For very large collections see
    /// ``parallelMinMaxNormalised(_:workers:)``.
    public static func minMaxNormalised(_ values: [Double]) -> [Double] {
        var lowest = Double.infinity
        var highest = -Double.infinity
        for value in values {
            guard value.isFinite else { return nanArray(count: values.count) }
            if value < lowest { lowest = value }
            if value > highest { highest = value }
        }
        guard lowest < highest else { return nanArray(count: values.count) }
        let inverseRange = 1 / (highest - lowest)
        return linearlyTransformed(values, offset: lowest, factor: inverseRange)
    }

    /// Z-score normalises a collection: each element becomes its standard
    /// score relative to the collection's own mean and (population)
    /// standard deviation.
    ///
    /// The result has mean `0` and population standard deviation `1`. An
    /// empty collection gives an empty result. If every element is the
    /// same the standard deviation is `0`, so every element maps to `NaN`.
    /// If any element is not finite, every element maps to `NaN`.
    ///
    /// The mean and variance are computed in two centred passes with
    /// multiple accumulators (fast, and stable for large offsets); if the
    /// sums overflow for extreme magnitudes it falls back to Welford's
    /// algorithm, so `[1e308, 1e308]` is `NaN`, not infinity. For very
    /// large collections see ``parallelZScoreNormalised(_:workers:)``.
    public static func zScoreNormalised(_ values: [Double]) -> [Double] {
        guard !values.isEmpty else { return [] }
        guard let (mean, standardDeviation) = meanAndStandardDeviation(values)
        else { return nanArray(count: values.count) }
        let inverse = 1 / standardDeviation
        return linearlyTransformed(values, offset: mean, factor: inverse)
    }


    // MARK: - Soft clamps

    /// Hyperbolic tangent soft clamp into `(-1, 1)`; `tanh(0) == 0`,
    /// infinities saturate to `±1`, `NaN` stays `NaN`.
    public static func tanh(number: Double) -> Double {
        Foundation.tanh(number)
    }

    /// Softsign soft clamp, `x / (1 + |x|)`, into `(-1, 1)`.
    /// It approaches its bounds more slowly than ``tanh(number:)``.
    /// Infinities saturate to `±1`; `NaN` stays `NaN`.
    public static func softsign(number: Double) -> Double {
        if number.isInfinite { return number > 0 ? 1 : -1 }
        return number / (1 + abs(number))
    }

    /// Arctangent soft clamp into `(0, 1)`: `atan(x) / pi + 0.5`.
    /// Infinities saturate to `1`/`0`; `NaN` stays `NaN`.
    public static func arctanNormalised(number: Double) -> Double {
        atan(number) / Double.pi + 0.5
    }

    // MARK: - Robust, winsorised, rank and quantile normalisation

    /// Robust score `(number - median) / interquartileRange`.
    /// A non-positive or `NaN` IQR gives `NaN`; infinite IQR gives `0`
    /// for finite inputs.
    public static func robustScale(
        number: Double, median: Double, interquartileRange: Double
    ) -> Double {
        guard interquartileRange > 0 else { return .nan }
        return (number - median) / interquartileRange
    }

    /// Linear-interpolation quantile (the common "type 7" definition):
    /// `probability` 0 is the minimum, 0.5 the median, 1 the maximum.
    /// Empty/non-finite collections and probabilities outside `0...1`
    /// (including `NaN`) give `NaN`.
    public static func quantile(_ values: [Double], probability: Double) -> Double {
        guard probability >= 0, probability <= 1,
              let sorted = sortedFinite(values), !sorted.isEmpty
        else { return .nan }
        return quantile(sorted: sorted, probability: probability)
    }

    /// Median/IQR normalisation. Unlike min-max/z-score, a few extreme
    /// outliers barely move the centre or scale. Empty gives `[]`;
    /// non-finite elements or zero IQR make every element `NaN`.
    public static func robustNormalised(_ values: [Double]) -> [Double] {
        guard let sorted = sortedFinite(values) else { return nanArray(count: values.count) }
        guard !sorted.isEmpty else { return [] }
        let median = quantile(sorted: sorted, probability: 0.5)
        let iqr = quantile(sorted: sorted, probability: 0.75)
            - quantile(sorted: sorted, probability: 0.25)
        guard iqr > 0 else { return nanArray(count: values.count) }
        return linearlyTransformed(values, offset: median, factor: 1 / iqr)
    }

    /// Clamps the tails at the given quantiles, preserving order and all
    /// non-tail values exactly. Quantiles must satisfy
    /// `0 <= lower <= upper <= 1`; otherwise, and for non-finite elements,
    /// every element is `NaN`. Empty gives `[]`.
    public static func winsorised(
        _ values: [Double], lowerQuantile: Double = 0.05, upperQuantile: Double = 0.95
    ) -> [Double] {
        guard let bounds = winsoriseBounds(values, lowerQuantile, upperQuantile)
        else { return values.isEmpty ? [] : nanArray(count: values.count) }
        return values.map { min(max($0, bounds.lower), bounds.upper) }
    }

    /// Winsorise first, then min-max normalise, so outliers land on
    /// `0`/`1` without compressing the bulk of the data. Same invalid
    /// input contract as ``winsorised(_:lowerQuantile:upperQuantile:)``;
    /// a constant winsorised range gives all `NaN`.
    public static func winsorisedMinMaxNormalised(
        _ values: [Double], lowerQuantile: Double = 0.05, upperQuantile: Double = 0.95
    ) -> [Double] {
        guard let bounds = winsoriseBounds(values, lowerQuantile, upperQuantile)
        else { return values.isEmpty ? [] : nanArray(count: values.count) }
        guard bounds.upper > bounds.lower else { return nanArray(count: values.count) }
        let factor = 1 / (bounds.upper - bounds.lower)
        return values.map { (min(max($0, bounds.lower), bounds.upper) - bounds.lower) * factor }
    }

    /// Average ranks scaled to `0...1`: smallest `0`, largest `1`, ties
    /// share their average rank. A single/constant collection gives
    /// `0.5`s. Empty gives `[]`; non-finite elements give all `NaN`.
    /// Sorting dominates the cost, so there is no parallel variant.
    public static func rankNormalised(_ values: [Double]) -> [Double] {
        guard let ranks = averageRanks(values) else {
            return values.isEmpty ? [] : nanArray(count: values.count)
        }
        guard values.count > 1 else { return values.map { _ in 0.5 } }
        let factor = 1 / Double(values.count - 1)
        return ranks.map { ($0 - 1) * factor }
    }

    /// Quantile transform to a uniform distribution — by construction
    /// this is ``rankNormalised(_:)`` (average ranks for ties).
    public static func quantileNormalisedToUniform(_ values: [Double]) -> [Double] {
        rankNormalised(values)
    }

    /// Quantile transform to a standard-normal shape: average ranks are
    /// mapped through the inverse normal CDF at plotting positions
    /// `(rank - 0.5) / n`, so results are always finite. A constant
    /// collection gives `0`s. Empty/non-finite as in ``rankNormalised``.
    public static func quantileNormalisedToNormal(_ values: [Double]) -> [Double] {
        guard let ranks = averageRanks(values) else {
            return values.isEmpty ? [] : nanArray(count: values.count)
        }
        let n = Double(values.count)
        return ranks.map { inverseNormalCDF(($0 - 0.5) / n) }
    }

    // MARK: - Vector norms, softmax, max-abs and decimal scaling

    /// Divides by the L1 norm, so absolute values sum to `1`.
    /// The zero vector stays zero. Empty gives `[]`; any non-finite
    /// element gives all `NaN`. Computed with max-abs prescaling, so
    /// extreme magnitudes do not overflow.
    public static func l1Normalised(_ values: [Double]) -> [Double] {
        guard let scale = maxAbs(values) else { return nanArray(count: values.count) }
        guard scale > 0 else { return values }
        let scaledSum = values.reduce(0) { $0 + abs($1 / scale) }
        return linearlyTransformed(values, offset: 0, factor: 1 / (scale * scaledSum))
    }

    /// Divides by the L2 (Euclidean) norm: a unit vector, preserving
    /// direction. The zero vector stays zero. Empty/non-finite and
    /// overflow behaviour as in ``l1Normalised(_:)``.
    public static func l2Normalised(_ values: [Double]) -> [Double] {
        guard let scale = maxAbs(values) else { return nanArray(count: values.count) }
        guard scale > 0 else { return values }
        let scaledNorm = values.reduce(0) { let x = $1 / scale; return $0 + x * x }.squareRoot()
        return linearlyTransformed(values, offset: 0, factor: 1 / (scale * scaledNorm))
    }

    /// Alias for ``l2Normalised(_:)``.
    public static func unitVector(_ values: [Double]) -> [Double] { l2Normalised(values) }

    /// Softmax: positive weights summing to `1`, larger inputs getting
    /// exponentially more weight. Shift-invariant and computed after
    /// subtracting the maximum, so large logits do not overflow.
    /// Empty gives `[]`; any non-finite element gives all `NaN`.
    public static func softmax(_ values: [Double]) -> [Double] {
        guard let maximum = finiteMaximum(values) else { return nanArray(count: values.count) }
        guard !values.isEmpty else { return [] }
        var output = values.map { exp($0 - maximum) }
        let sum = output.reduce(0, +)
        for index in output.indices { output[index] /= sum }
        return output
    }

    /// Log-softmax, computed directly (not as `log(softmax)`) so very
    /// negative results stay accurate instead of underflowing to `-inf`
    /// through a denormal probability. Same contract as ``softmax``.
    public static func logSoftmax(_ values: [Double]) -> [Double] {
        guard let maximum = finiteMaximum(values) else { return nanArray(count: values.count) }
        guard !values.isEmpty else { return [] }
        let logSum = maximum + log(values.reduce(0) { $0 + exp($1 - maximum) })
        return values.map { $0 - logSum }
    }

    /// Divides by the largest absolute value, mapping into `[-1, 1]`
    /// while preserving sign and zero. The zero vector stays zero.
    /// Empty gives `[]`; non-finite elements give all `NaN`.
    public static func maxAbsNormalised(_ values: [Double]) -> [Double] {
        guard let scale = maxAbs(values) else { return nanArray(count: values.count) }
        guard scale > 0 else { return values }
        return linearlyTransformed(values, offset: 0, factor: 1 / scale)
    }

    /// Decimal scaling: divides by the smallest power of ten that brings
    /// the largest absolute value below `1` (e.g. `[-250, 50]` →
    /// `[-0.25, 0.05]`). The zero vector stays zero. Empty gives `[]`;
    /// non-finite elements give all `NaN`.
    public static func decimalScaled(_ values: [Double]) -> [Double] {
        guard let scale = maxAbs(values) else { return nanArray(count: values.count) }
        guard scale > 0 else { return values }
        let exponent = floor(log10(scale)) + 1
        return linearlyTransformed(values, offset: 0, factor: pow(10, -exponent))
    }

    // MARK: - Power transforms

    /// Box-Cox transform for positive values:
    /// `(x^lambda - 1) / lambda`, or `log(x)` when `lambda == 0`.
    /// Non-positive `number` or non-finite `lambda` gives `NaN`.
    public static func boxCox(number: Double, lambda: Double) -> Double {
        guard number > 0, lambda.isFinite else { return .nan }
        if lambda == 0 { return log(number) }
        return (pow(number, lambda) - 1) / lambda
    }

    /// ``boxCox(number:lambda:)`` over a collection; any non-positive or
    /// non-finite element (or non-finite lambda) gives all `NaN`.
    public static func boxCoxNormalised(_ values: [Double], lambda: Double) -> [Double] {
        guard lambda.isFinite, values.allSatisfy({ $0 > 0 && $0.isFinite })
        else { return values.isEmpty && lambda.isFinite ? [] : nanArray(count: values.count) }
        return values.map { boxCox(number: $0, lambda: lambda) }
    }

    /// Yeo-Johnson transform: Box-Cox's extension to zero and negative
    /// values. Non-finite `number`/`lambda` gives `NaN`.
    public static func yeoJohnson(number: Double, lambda: Double) -> Double {
        guard number.isFinite, lambda.isFinite else { return .nan }
        if number >= 0 {
            return lambda == 0 ? log1p(number) : (pow(number + 1, lambda) - 1) / lambda
        }
        return lambda == 2 ? -log1p(-number)
            : -(pow(-number + 1, 2 - lambda) - 1) / (2 - lambda)
    }

    /// ``yeoJohnson(number:lambda:)`` over a collection; any non-finite
    /// element or lambda gives all `NaN`. Empty gives `[]`.
    public static func yeoJohnsonNormalised(_ values: [Double], lambda: Double) -> [Double] {
        guard lambda.isFinite, values.allSatisfy(\.isFinite)
        else { return values.isEmpty && lambda.isFinite ? [] : nanArray(count: values.count) }
        return values.map { yeoJohnson(number: $0, lambda: lambda) }
    }

    // MARK: - Batch and layer normalisation

    /// Layer normalisation: each row is centred/scaled by its own mean
    /// and population variance, then `gamma * x + beta` is applied.
    /// `epsilon` (finite, `>= 0`) stabilises constant rows, which map to
    /// `beta` instead of `NaN`. Ragged rows, non-finite values or invalid
    /// parameters give a same-shaped all-`NaN` result. Empty gives `[]`.
    public static func layerNormalised(
        _ rows: [[Double]], epsilon: Double = 1e-5, gamma: Double = 1, beta: Double = 0
    ) -> [[Double]] {
        guard validMatrix(rows, epsilon, gamma, beta) else { return nanMatrix(rows) }
        return rows.map { normalisedRow($0, epsilon: epsilon, gamma: gamma, beta: beta) }
    }

    /// Batch normalisation: each column is centred/scaled by the
    /// column's mean and population variance across rows, then
    /// `gamma * x + beta` is applied. Contract as in
    /// ``layerNormalised(_:epsilon:gamma:beta:)``.
    public static func batchNormalised(
        _ rows: [[Double]], epsilon: Double = 1e-5, gamma: Double = 1, beta: Double = 0
    ) -> [[Double]] {
        guard validMatrix(rows, epsilon, gamma, beta) else { return nanMatrix(rows) }
        guard let columns = rows.first?.count, columns > 0 else { return rows }
        var means = [Double](repeating: 0, count: columns)
        for row in rows { for column in 0..<columns { means[column] += row[column] } }
        for column in 0..<columns { means[column] /= Double(rows.count) }
        var variances = [Double](repeating: 0, count: columns)
        for row in rows {
            for column in 0..<columns {
                let difference = row[column] - means[column]
                variances[column] += difference * difference
            }
        }
        let factors = (0..<columns).map {
            gamma / (variances[$0] / Double(rows.count) + epsilon).squareRoot()
        }
        return rows.map { row in
            (0..<columns).map { (row[$0] - means[$0]) * factors[$0] + beta }
        }
    }

    // MARK: - Parallel collection normalisation

    /// ``minMaxNormalised(_:)`` computed across multiple threads.
    ///
    /// Same contract and, element for element, the same results as the
    /// serial version: the bounds are exact minima/maxima and each element
    /// is transformed independently, so parallelism changes only the
    /// speed. Below ``parallelThreshold`` elements the serial version is
    /// used, because thread dispatch would cost more than it saves.
    ///
    /// - Parameter workers: Degree of parallelism. `0` (the default) uses
    ///   the number of active processors. The work is split into several
    ///   chunks per worker for load balancing; the actual thread count is
    ///   chosen by the system.
    public static func parallelMinMaxNormalised(
        _ values: [Double],
        workers: Int = 0
    ) -> [Double] {
        let ranges = chunkRanges(count: values.count, workers: workers)
        guard ranges.count > 1 else { return minMaxNormalised(values) }

        var bounds = [(lowest: Double, highest: Double, finite: Bool)](
            repeating: (.infinity, -.infinity, true), count: ranges.count)
        values.withUnsafeBufferPointer { source in
            bounds.withUnsafeMutableBufferPointer { slots in
                DispatchQueue.concurrentPerform(iterations: ranges.count) { chunk in
                    var lowest = Double.infinity
                    var highest = -Double.infinity
                    for index in ranges[chunk] {
                        let value = source[index]
                        guard value.isFinite else {
                            slots[chunk] = (lowest, highest, false)
                            return
                        }
                        if value < lowest { lowest = value }
                        if value > highest { highest = value }
                    }
                    slots[chunk] = (lowest, highest, true)
                }
            }
        }
        guard bounds.allSatisfy(\.finite) else { return nanArray(count: values.count) }
        let lowest = bounds.map(\.lowest).min()!
        let highest = bounds.map(\.highest).max()!
        guard lowest < highest else { return nanArray(count: values.count) }
        let inverseRange = 1 / (highest - lowest)
        return linearlyTransformedInParallel(
            values, ranges: ranges, offset: lowest, factor: inverseRange)
    }

    /// ``zScoreNormalised(_:)`` computed across multiple threads.
    ///
    /// Same contract as the serial version. The mean and variance are
    /// reduced per chunk and combined, so results can differ from the
    /// serial version (and between worker counts) in the last bits; for a
    /// fixed worker count the result is deterministic. If the chunk sums
    /// overflow for extreme magnitudes it falls back to the serial
    /// version. Below ``parallelThreshold`` elements the serial version
    /// is used.
    ///
    /// - Parameter workers: Degree of parallelism; `0` uses the number of
    ///   active processors.
    public static func parallelZScoreNormalised(
        _ values: [Double],
        workers: Int = 0
    ) -> [Double] {
        let ranges = chunkRanges(count: values.count, workers: workers)
        guard ranges.count > 1 else { return zScoreNormalised(values) }

        var sums = [Double](repeating: 0, count: ranges.count)
        var finite = [Bool](repeating: true, count: ranges.count)
        values.withUnsafeBufferPointer { source in
            sums.withUnsafeMutableBufferPointer { sumSlots in
                finite.withUnsafeMutableBufferPointer { finiteSlots in
                    DispatchQueue.concurrentPerform(iterations: ranges.count) { chunk in
                        var sum0 = 0.0, sum1 = 0.0, sum2 = 0.0, sum3 = 0.0
                        var index = ranges[chunk].lowerBound
                        let end = ranges[chunk].upperBound
                        while index + 4 <= end {
                            let a = source[index], b = source[index + 1]
                            let c = source[index + 2], d = source[index + 3]
                            guard a.isFinite, b.isFinite, c.isFinite, d.isFinite else {
                                finiteSlots[chunk] = false
                                return
                            }
                            sum0 += a; sum1 += b; sum2 += c; sum3 += d
                            index += 4
                        }
                        while index < end {
                            let value = source[index]
                            guard value.isFinite else {
                                finiteSlots[chunk] = false
                                return
                            }
                            sum0 += value
                            index += 1
                        }
                        sumSlots[chunk] = (sum0 + sum1) + (sum2 + sum3)
                    }
                }
            }
        }
        guard finite.allSatisfy({ $0 }) else { return nanArray(count: values.count) }
        let mean = sums.reduce(0, +) / Double(values.count)
        guard mean.isFinite else { return zScoreNormalised(values) }

        var squaredSums = [Double](repeating: 0, count: ranges.count)
        values.withUnsafeBufferPointer { source in
            squaredSums.withUnsafeMutableBufferPointer { slots in
                DispatchQueue.concurrentPerform(iterations: ranges.count) { chunk in
                    var sum0 = 0.0, sum1 = 0.0, sum2 = 0.0, sum3 = 0.0
                    var index = ranges[chunk].lowerBound
                    let end = ranges[chunk].upperBound
                    while index + 4 <= end {
                        let a = source[index] - mean, b = source[index + 1] - mean
                        let c = source[index + 2] - mean, d = source[index + 3] - mean
                        sum0 += a * a; sum1 += b * b; sum2 += c * c; sum3 += d * d
                        index += 4
                    }
                    while index < end {
                        let difference = source[index] - mean
                        sum0 += difference * difference
                        index += 1
                    }
                    slots[chunk] = (sum0 + sum1) + (sum2 + sum3)
                }
            }
        }
        let variance = squaredSums.reduce(0, +) / Double(values.count)
        guard variance.isFinite else { return zScoreNormalised(values) }
        let standardDeviation = variance.squareRoot()
        guard standardDeviation > 0 else { return nanArray(count: values.count) }
        let inverse = 1 / standardDeviation
        return linearlyTransformedInParallel(
            values, ranges: ranges, offset: mean, factor: inverse)
    }

    /// ``sigmoid(number:)`` applied to every element, across multiple
    /// threads.
    ///
    /// `exp` dominates the cost, so this is where parallelism pays off
    /// most: each element is independent and the results are identical to
    /// mapping ``sigmoid(number:)`` serially. Below
    /// ``parallelThreshold`` elements the serial map is used.
    ///
    /// - Parameter workers: Degree of parallelism; `0` uses the number of
    ///   active processors.
    public static func parallelSigmoid(
        _ values: [Double],
        workers: Int = 0
    ) -> [Double] {
        let ranges = chunkRanges(count: values.count, workers: workers)
        var output = [Double](unsafeUninitializedCapacity: values.count) { _, initialized in
            initialized = values.count
        }
        values.withUnsafeBufferPointer { source in
            output.withUnsafeMutableBufferPointer { destination in
                guard let sourceBase = source.baseAddress,
                      let destinationBase = destination.baseAddress
                else { return }
                if ranges.count > 1 {
                    DispatchQueue.concurrentPerform(iterations: ranges.count) { chunk in
                        for index in ranges[chunk] {
                            destinationBase[index] = sigmoid(number: sourceBase[index])
                        }
                    }
                } else {
                    for index in 0..<source.count {
                        destinationBase[index] = sigmoid(number: sourceBase[index])
                    }
                }
            }
        }
        return output
    }


    /// Parallel elementwise soft clamps; identical to mapping the serial
    /// functions. Below ``parallelThreshold`` the serial map is used.
    public static func parallelTanh(_ values: [Double], workers: Int = 0) -> [Double] {
        parallelMap(values, workers: workers) { tanh(number: $0) }
    }
    public static func parallelSoftsign(_ values: [Double], workers: Int = 0) -> [Double] {
        parallelMap(values, workers: workers) { softsign(number: $0) }
    }
    public static func parallelArctanNormalised(_ values: [Double], workers: Int = 0) -> [Double] {
        parallelMap(values, workers: workers) { arctanNormalised(number: $0) }
    }

    /// Parallel robust normalisation. Median/IQR come from a serial sort;
    /// the transform is chunked. Results match ``robustNormalised``.
    public static func parallelRobustNormalised(_ values: [Double], workers: Int = 0) -> [Double] {
        guard let sorted = sortedFinite(values) else { return nanArray(count: values.count) }
        guard !sorted.isEmpty else { return [] }
        let median = quantile(sorted: sorted, probability: 0.5)
        let iqr = quantile(sorted: sorted, probability: 0.75)
            - quantile(sorted: sorted, probability: 0.25)
        guard iqr > 0 else { return nanArray(count: values.count) }
        return parallelLinear(values, workers: workers, offset: median, factor: 1 / iqr)
    }

    /// Parallel winsorised min-max. Quantile bounds come from a serial
    /// sort; clamping/transform is chunked and matches the serial result.
    public static func parallelWinsorisedMinMaxNormalised(
        _ values: [Double], lowerQuantile: Double = 0.05,
        upperQuantile: Double = 0.95, workers: Int = 0
    ) -> [Double] {
        guard let bounds = winsoriseBounds(values, lowerQuantile, upperQuantile)
        else { return values.isEmpty ? [] : nanArray(count: values.count) }
        guard bounds.upper > bounds.lower else { return nanArray(count: values.count) }
        let factor = 1 / (bounds.upper - bounds.lower)
        return parallelMap(values, workers: workers) {
            (min(max($0, bounds.lower), bounds.upper) - bounds.lower) * factor
        }
    }

    /// Parallel L1/L2/max-abs/decimal scaling. Reductions are chunked;
    /// L1/L2 can differ from serial in the last bits, max-abs and decimal
    /// scaling are exact. Same contracts as the serial versions.
    public static func parallelL1Normalised(_ values: [Double], workers: Int = 0) -> [Double] {
        guard let scale = parallelMaxAbs(values, workers: workers)
        else { return nanArray(count: values.count) }
        guard scale > 0 else { return values }
        let ranges = chunkRanges(count: values.count, workers: workers)
        let scaledSum = parallelReduce(values, ranges: ranges) { abs($0 / scale) }
        return parallelLinear(values, workers: workers, offset: 0,
                              factor: 1 / (scale * scaledSum))
    }
    public static func parallelL2Normalised(_ values: [Double], workers: Int = 0) -> [Double] {
        guard let scale = parallelMaxAbs(values, workers: workers)
        else { return nanArray(count: values.count) }
        guard scale > 0 else { return values }
        let ranges = chunkRanges(count: values.count, workers: workers)
        let scaledNorm = parallelReduce(values, ranges: ranges) {
            let x = $0 / scale; return x * x
        }.squareRoot()
        return parallelLinear(values, workers: workers, offset: 0,
                              factor: 1 / (scale * scaledNorm))
    }
    public static func parallelMaxAbsNormalised(_ values: [Double], workers: Int = 0) -> [Double] {
        guard let scale = parallelMaxAbs(values, workers: workers)
        else { return nanArray(count: values.count) }
        guard scale > 0 else { return values }
        return parallelLinear(values, workers: workers, offset: 0, factor: 1 / scale)
    }
    public static func parallelDecimalScaled(_ values: [Double], workers: Int = 0) -> [Double] {
        guard let scale = parallelMaxAbs(values, workers: workers)
        else { return nanArray(count: values.count) }
        guard scale > 0 else { return values }
        let exponent = floor(log10(scale)) + 1
        return parallelLinear(values, workers: workers, offset: 0, factor: pow(10, -exponent))
    }

    /// Parallel softmax/log-softmax: chunked maximum and sum reductions,
    /// then a chunked transform. Can differ from serial in the last bits.
    public static func parallelSoftmax(_ values: [Double], workers: Int = 0) -> [Double] {
        guard let maximum = parallelMaximum(values, workers: workers)
        else { return nanArray(count: values.count) }
        guard !values.isEmpty else { return [] }
        let ranges = chunkRanges(count: values.count, workers: workers)
        let sum = parallelReduce(values, ranges: ranges) { exp($0 - maximum) }
        return parallelMap(values, workers: workers) { exp($0 - maximum) / sum }
    }
    public static func parallelLogSoftmax(_ values: [Double], workers: Int = 0) -> [Double] {
        guard let maximum = parallelMaximum(values, workers: workers)
        else { return nanArray(count: values.count) }
        guard !values.isEmpty else { return [] }
        let ranges = chunkRanges(count: values.count, workers: workers)
        let logSum = maximum + log(parallelReduce(values, ranges: ranges) { exp($0 - maximum) })
        return parallelMap(values, workers: workers) { $0 - logSum }
    }

    /// Parallel Box-Cox/Yeo-Johnson: validation and transform chunked;
    /// identical to the serial results.
    public static func parallelBoxCoxNormalised(
        _ values: [Double], lambda: Double, workers: Int = 0
    ) -> [Double] {
        guard lambda.isFinite else { return nanArray(count: values.count) }
        guard parallelAllSatisfy(values, workers: workers, { $0 > 0 && $0.isFinite })
        else { return nanArray(count: values.count) }
        return parallelMap(values, workers: workers) { boxCox(number: $0, lambda: lambda) }
    }
    public static func parallelYeoJohnsonNormalised(
        _ values: [Double], lambda: Double, workers: Int = 0
    ) -> [Double] {
        guard lambda.isFinite else { return nanArray(count: values.count) }
        guard parallelAllSatisfy(values, workers: workers, \.isFinite)
        else { return nanArray(count: values.count) }
        return parallelMap(values, workers: workers) { yeoJohnson(number: $0, lambda: lambda) }
    }

    /// Parallel layer normalisation: rows are independent and are
    /// distributed across threads when there are enough of them.
    public static func parallelLayerNormalised(
        _ rows: [[Double]], epsilon: Double = 1e-5,
        gamma: Double = 1, beta: Double = 0, workers: Int = 0
    ) -> [[Double]] {
        guard validMatrix(rows, epsilon, gamma, beta) else { return nanMatrix(rows) }
        let total = rows.reduce(0) { $0 + $1.count }
        guard total >= parallelThreshold, rows.count > 1 else {
            return layerNormalised(rows, epsilon: epsilon, gamma: gamma, beta: beta)
        }
        var output = [[Double]](repeating: [], count: rows.count)
        output.withUnsafeMutableBufferPointer { slots in
            DispatchQueue.concurrentPerform(iterations: rows.count) { row in
                slots[row] = normalisedRow(rows[row], epsilon: epsilon, gamma: gamma, beta: beta)
            }
        }
        return output
    }

    /// Collections smaller than this are normalised serially even by the
    /// parallel methods: dispatching chunks would cost more than the work.
    public static let parallelThreshold = 16_384

    // MARK: - Internals


    private static func sortedFinite(_ values: [Double]) -> [Double]? {
        guard values.allSatisfy(\.isFinite) else { return nil }
        return values.sorted()
    }

    private static func quantile(sorted: [Double], probability: Double) -> Double {
        let position = probability * Double(sorted.count - 1)
        let lower = Int(floor(position))
        let upper = min(lower + 1, sorted.count - 1)
        return sorted[lower] + (sorted[upper] - sorted[lower]) * (position - Double(lower))
    }

    private static func winsoriseBounds(
        _ values: [Double], _ lowerQuantile: Double, _ upperQuantile: Double
    ) -> (lower: Double, upper: Double)? {
        guard lowerQuantile >= 0, upperQuantile <= 1, lowerQuantile <= upperQuantile,
              let sorted = sortedFinite(values), !sorted.isEmpty
        else { return nil }
        return (quantile(sorted: sorted, probability: lowerQuantile),
                quantile(sorted: sorted, probability: upperQuantile))
    }

    /// 1-based average ranks, or nil for empty/non-finite input.
    private static func averageRanks(_ values: [Double]) -> [Double]? {
        guard !values.isEmpty, values.allSatisfy(\.isFinite) else { return nil }
        let order = values.indices.sorted { values[$0] < values[$1] }
        var ranks = [Double](repeating: 0, count: values.count)
        var start = 0
        while start < order.count {
            var end = start
            while end + 1 < order.count, values[order[end + 1]] == values[order[start]] {
                end += 1
            }
            let average = Double(start + end) / 2 + 1
            for position in start...end { ranks[order[position]] = average }
            start = end + 1
        }
        return ranks
    }

    /// Largest absolute value, nil if any element is non-finite.
    /// Empty gives 0, which callers treat as the zero vector.
    private static func maxAbs(_ values: [Double]) -> Double? {
        var result = 0.0
        for value in values {
            guard value.isFinite else { return nil }
            result = max(result, abs(value))
        }
        return result
    }

    private static func finiteMaximum(_ values: [Double]) -> Double? {
        var result = -Double.infinity
        for value in values {
            guard value.isFinite else { return nil }
            result = max(result, value)
        }
        return values.isEmpty ? -Double.infinity : result
    }

    /// Acklam's rational approximation to the inverse normal CDF
    /// (absolute error below 1.15e-9 over the open interval).
    private static func inverseNormalCDF(_ p: Double) -> Double {
        let a = [-3.969683028665376e+01, 2.209460984245205e+02,
                 -2.759285104469687e+02, 1.383577518672690e+02,
                 -3.066479806614716e+01, 2.506628277459239e+00]
        let b = [-5.447609879822406e+01, 1.615858368580409e+02,
                 -1.556989798598866e+02, 6.680131188771972e+01,
                 -1.328068155288572e+01]
        let c = [-7.784894002430293e-03, -3.223964580411365e-01,
                 -2.400758277161838e+00, -2.549732539343734e+00,
                 4.374664141464968e+00, 2.938163982698783e+00]
        let d = [7.784695709041462e-03, 3.224671290700398e-01,
                 2.445134137142996e+00, 3.754408661907416e+00]
        let low = 0.02425
        if p < low {
            let q = (-2 * log(p)).squareRoot()
            return (((((c[0] * q + c[1]) * q + c[2]) * q + c[3]) * q + c[4]) * q + c[5])
                / ((((d[0] * q + d[1]) * q + d[2]) * q + d[3]) * q + 1)
        }
        if p > 1 - low {
            let q = (-2 * log(1 - p)).squareRoot()
            return -(((((c[0] * q + c[1]) * q + c[2]) * q + c[3]) * q + c[4]) * q + c[5])
                / ((((d[0] * q + d[1]) * q + d[2]) * q + d[3]) * q + 1)
        }
        let q = p - 0.5
        let r = q * q
        return (((((a[0] * r + a[1]) * r + a[2]) * r + a[3]) * r + a[4]) * r + a[5]) * q
            / (((((b[0] * r + b[1]) * r + b[2]) * r + b[3]) * r + b[4]) * r + 1)
    }

    private static func validMatrix(
        _ rows: [[Double]], _ epsilon: Double, _ gamma: Double, _ beta: Double
    ) -> Bool {
        guard epsilon.isFinite, epsilon >= 0, gamma.isFinite, beta.isFinite else { return false }
        guard let columns = rows.first?.count else { return true }
        return rows.allSatisfy { $0.count == columns && $0.allSatisfy(\.isFinite) }
    }

    private static func nanMatrix(_ rows: [[Double]]) -> [[Double]] {
        rows.map { [Double](repeating: .nan, count: $0.count) }
    }

    private static func normalisedRow(
        _ row: [Double], epsilon: Double, gamma: Double, beta: Double
    ) -> [Double] {
        guard !row.isEmpty else { return [] }
        let mean = row.reduce(0, +) / Double(row.count)
        let variance = row.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(row.count)
        let factor = gamma / (variance + epsilon).squareRoot()
        return row.map { ($0 - mean) * factor + beta }
    }

    private static func parallelMap(
        _ values: [Double], workers: Int, _ transform: @escaping (Double) -> Double
    ) -> [Double] {
        let ranges = chunkRanges(count: values.count, workers: workers)
        guard ranges.count > 1 else { return values.map(transform) }
        var output = [Double](unsafeUninitializedCapacity: values.count) { _, initialized in
            initialized = values.count
        }
        values.withUnsafeBufferPointer { source in
            output.withUnsafeMutableBufferPointer { destination in
                guard let sourceBase = source.baseAddress,
                      let destinationBase = destination.baseAddress
                else { return }
                DispatchQueue.concurrentPerform(iterations: ranges.count) { chunk in
                    for index in ranges[chunk] {
                        destinationBase[index] = transform(sourceBase[index])
                    }
                }
            }
        }
        return output
    }

    private static func parallelLinear(
        _ values: [Double], workers: Int, offset: Double, factor: Double
    ) -> [Double] {
        let ranges = chunkRanges(count: values.count, workers: workers)
        guard ranges.count > 1 else {
            return linearlyTransformed(values, offset: offset, factor: factor)
        }
        return linearlyTransformedInParallel(values, ranges: ranges, offset: offset, factor: factor)
    }

    private static func parallelReduce(
        _ values: [Double], ranges: [Range<Int>], _ term: @escaping (Double) -> Double
    ) -> Double {
        guard ranges.count > 1 else { return values.reduce(0) { $0 + term($1) } }
        var partials = [Double](repeating: 0, count: ranges.count)
        values.withUnsafeBufferPointer { source in
            partials.withUnsafeMutableBufferPointer { slots in
                DispatchQueue.concurrentPerform(iterations: ranges.count) { chunk in
                    var sum = 0.0
                    for index in ranges[chunk] { sum += term(source[index]) }
                    slots[chunk] = sum
                }
            }
        }
        return partials.reduce(0, +)
    }

    private static func parallelAllSatisfy(
        _ values: [Double], workers: Int, _ predicate: @escaping (Double) -> Bool
    ) -> Bool {
        let ranges = chunkRanges(count: values.count, workers: workers)
        guard ranges.count > 1 else { return values.allSatisfy(predicate) }
        var flags = [Bool](repeating: true, count: ranges.count)
        values.withUnsafeBufferPointer { source in
            flags.withUnsafeMutableBufferPointer { slots in
                DispatchQueue.concurrentPerform(iterations: ranges.count) { chunk in
                    for index in ranges[chunk] where !predicate(source[index]) {
                        slots[chunk] = false
                        return
                    }
                }
            }
        }
        return flags.allSatisfy { $0 }
    }

    private static func parallelMaxAbs(_ values: [Double], workers: Int) -> Double? {
        let ranges = chunkRanges(count: values.count, workers: workers)
        guard ranges.count > 1 else { return maxAbs(values) }
        var partials = [Double](repeating: 0, count: ranges.count)
        var finite = [Bool](repeating: true, count: ranges.count)
        values.withUnsafeBufferPointer { source in
            partials.withUnsafeMutableBufferPointer { slots in
                finite.withUnsafeMutableBufferPointer { finiteSlots in
                    DispatchQueue.concurrentPerform(iterations: ranges.count) { chunk in
                        var result = 0.0
                        for index in ranges[chunk] {
                            let value = source[index]
                            guard value.isFinite else {
                                finiteSlots[chunk] = false
                                return
                            }
                            result = max(result, abs(value))
                        }
                        slots[chunk] = result
                    }
                }
            }
        }
        guard finite.allSatisfy({ $0 }) else { return nil }
        return partials.max() ?? 0
    }

    private static func parallelMaximum(_ values: [Double], workers: Int) -> Double? {
        let ranges = chunkRanges(count: values.count, workers: workers)
        guard ranges.count > 1 else { return finiteMaximum(values) }
        var partials = [Double](repeating: -.infinity, count: ranges.count)
        var finite = [Bool](repeating: true, count: ranges.count)
        values.withUnsafeBufferPointer { source in
            partials.withUnsafeMutableBufferPointer { slots in
                finite.withUnsafeMutableBufferPointer { finiteSlots in
                    DispatchQueue.concurrentPerform(iterations: ranges.count) { chunk in
                        var result = -Double.infinity
                        for index in ranges[chunk] {
                            let value = source[index]
                            guard value.isFinite else {
                                finiteSlots[chunk] = false
                                return
                            }
                            result = max(result, value)
                        }
                        slots[chunk] = result
                    }
                }
            }
        }
        guard finite.allSatisfy({ $0 }) else { return nil }
        return partials.max() ?? -.infinity
    }

    private static func nanArray(count: Int) -> [Double] {
        [Double](repeating: .nan, count: count)
    }

    /// `(value - offset) * factor` for every element, into a fresh array
    /// that is written once, without being zero-filled first. Coefficients
    /// rather than a closure, so the loop body is plain arithmetic the
    /// compiler can vectorise.
    private static func linearlyTransformed(
        _ values: [Double],
        offset: Double,
        factor: Double
    ) -> [Double] {
        [Double](unsafeUninitializedCapacity: values.count) { destination, initialized in
            values.withUnsafeBufferPointer { source in
                guard let sourceBase = source.baseAddress,
                      let destinationBase = destination.baseAddress
                else { return }
                for index in 0..<source.count {
                    destinationBase[index] = (sourceBase[index] - offset) * factor
                }
            }
            initialized = values.count
        }
    }

    private static func linearlyTransformedInParallel(
        _ values: [Double],
        ranges: [Range<Int>],
        offset: Double,
        factor: Double
    ) -> [Double] {
        var output = [Double](unsafeUninitializedCapacity: values.count) { _, initialized in
            initialized = values.count
        }
        values.withUnsafeBufferPointer { source in
            output.withUnsafeMutableBufferPointer { destination in
                guard let sourceBase = source.baseAddress,
                      let destinationBase = destination.baseAddress
                else { return }
                DispatchQueue.concurrentPerform(iterations: ranges.count) { chunk in
                    for index in ranges[chunk] {
                        destinationBase[index] = (sourceBase[index] - offset) * factor
                    }
                }
            }
        }
        return output
    }

    /// Splits `count` elements into chunk ranges, or returns a single
    /// range when parallel work is not worthwhile.
    private static func chunkRanges(count: Int, workers: Int) -> [Range<Int>] {
        guard count >= parallelThreshold else { return [0..<count] }
        let degree = workers > 0
            ? workers
            : ProcessInfo.processInfo.activeProcessorCount
        // Several chunks per worker: the tail of one slow chunk then
        // cannot hold up the whole computation.
        let chunkCount = min(max(degree, 1) * 4, count / 4096)
        guard chunkCount > 1 else { return [0..<count] }
        let chunkSize = (count + chunkCount - 1) / chunkCount
        return stride(from: 0, to: count, by: chunkSize).map {
            $0..<min($0 + chunkSize, count)
        }
    }

    /// Mean and population standard deviation, or `nil` when the
    /// collection is empty, constant, or contains a non-finite element.
    private static func meanAndStandardDeviation(
        _ values: [Double]
    ) -> (mean: Double, standardDeviation: Double)? {
        var sum0 = 0.0, sum1 = 0.0, sum2 = 0.0, sum3 = 0.0
        var index = 0
        while index + 4 <= values.count {
            let a = values[index], b = values[index + 1]
            let c = values[index + 2], d = values[index + 3]
            guard a.isFinite, b.isFinite, c.isFinite, d.isFinite else { return nil }
            sum0 += a; sum1 += b; sum2 += c; sum3 += d
            index += 4
        }
        while index < values.count {
            let value = values[index]
            guard value.isFinite else { return nil }
            sum0 += value
            index += 1
        }
        let mean = ((sum0 + sum1) + (sum2 + sum3)) / Double(values.count)
        guard mean.isFinite else {
            return welfordMeanAndStandardDeviation(values)
        }
        var square0 = 0.0, square1 = 0.0, square2 = 0.0, square3 = 0.0
        index = 0
        while index + 4 <= values.count {
            let a = values[index] - mean, b = values[index + 1] - mean
            let c = values[index + 2] - mean, d = values[index + 3] - mean
            square0 += a * a; square1 += b * b; square2 += c * c; square3 += d * d
            index += 4
        }
        while index < values.count {
            let difference = values[index] - mean
            square0 += difference * difference
            index += 1
        }
        let variance = ((square0 + square1) + (square2 + square3)) / Double(values.count)
        guard variance.isFinite else {
            return welfordMeanAndStandardDeviation(values)
        }
        let standardDeviation = variance.squareRoot()
        guard standardDeviation > 0 else { return nil }
        return (mean, standardDeviation)
    }

    /// Welford's algorithm: slower (a division per element, serially
    /// dependent), but it does not overflow on extreme magnitudes.
    private static func welfordMeanAndStandardDeviation(
        _ values: [Double]
    ) -> (mean: Double, standardDeviation: Double)? {
        var count = 0.0
        var mean = 0.0
        var sumOfSquaredDifferences = 0.0
        for value in values {
            guard value.isFinite else { return nil }
            count += 1
            let delta = value - mean
            mean += delta / count
            sumOfSquaredDifferences += delta * (value - mean)
        }
        guard count > 0 else { return nil }
        let standardDeviation = (sumOfSquaredDifferences / count).squareRoot()
        guard standardDeviation > 0 else { return nil }
        return (mean, standardDeviation)
    }
}
