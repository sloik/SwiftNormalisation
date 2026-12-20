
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

    /// Collections smaller than this are normalised serially even by the
    /// parallel methods: dispatching chunks would cost more than the work.
    public static let parallelThreshold = 16_384

    // MARK: - Internals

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
