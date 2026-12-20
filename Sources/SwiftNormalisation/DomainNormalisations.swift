import Foundation

extension Normalisation {

    // MARK: - Shaped and piecewise scales (UI, graphics, calibration curves)

    /// Piecewise-linear scale through `stops` — the multi-stop version of
    /// ``scale(number:minMeasure:maxMeasure:minScale:maxScale:)``, as in
    /// colour ramps and calibration curves. Stop inputs must be finite and
    /// strictly increasing and outputs finite, with at least two stops;
    /// anything else is `NaN`. Outside the end stops the end segment is
    /// extrapolated, unless `clamped` stops at the end outputs.
    public static func piecewiseLinearScale(
        number: Double,
        stops: [(input: Double, output: Double)],
        clamped: Bool = false
    ) -> Double {
        guard stops.count >= 2,
              stops.allSatisfy({ $0.input.isFinite && $0.output.isFinite }),
              zip(stops, stops.dropFirst()).allSatisfy({ $0.input < $1.input }),
              !number.isNaN
        else { return .nan }
        if clamped {
            if number <= stops[0].input { return stops[0].output }
            if number >= stops[stops.count - 1].input { return stops[stops.count - 1].output }
        }
        let segment: Int
        if number <= stops[0].input {
            segment = 0
        } else if number >= stops[stops.count - 1].input {
            segment = stops.count - 2
        } else {
            segment = stops.indices.dropFirst().first { number <= stops[$0].input }! - 1
        }
        let a = stops[segment], b = stops[segment + 1]
        return a.output + (b.output - a.output) * (number - a.input) / (b.input - a.input)
    }

    /// Smoothstep easing: clamped linear progress `t` in `0...1` shaped by
    /// `3t² - 2t³` — zero slope at both ends, `0.5` in the middle. Bounds
    /// may be reversed; a degenerate range is `NaN`.
    public static func smoothstep(number: Double, from min: Double, to max: Double) -> Double {
        let t = clampedScaleFrom0To1(number: number, from: min, to: max)
        guard !t.isNaN else { return .nan }
        return t * t * (3 - 2 * t)
    }

    /// Smootherstep easing (Perlin): `6t⁵ - 15t⁴ + 10t³`, with zero first
    /// and second derivatives at both ends. Same contract as
    /// ``smoothstep(number:from:to:)``.
    public static func smootherstep(number: Double, from min: Double, to max: Double) -> Double {
        let t = clampedScaleFrom0To1(number: number, from: min, to: max)
        guard !t.isNaN else { return .nan }
        return t * t * t * (t * (t * 6 - 15) + 10)
    }

    /// Gamma-shaped scale: clamped progress raised to `gamma`. `gamma > 1`
    /// spends more of the range near `0` (display gamma, easing in),
    /// `gamma < 1` near `1`. Non-positive or non-finite `gamma`, and a
    /// degenerate range, give `NaN`.
    public static func gammaScale(
        number: Double, from min: Double, to max: Double, gamma: Double
    ) -> Double {
        guard gamma > 0, gamma.isFinite else { return .nan }
        let t = clampedScaleFrom0To1(number: number, from: min, to: max)
        guard !t.isNaN else { return .nan }
        return pow(t, gamma)
    }

    /// Scales to `-1...1` (bipolar), extrapolating like ``scale``.
    public static func scaleToMinus1To1(number: Double, from min: Double, to max: Double) -> Double {
        scale(number: number, minMeasure: min, maxMeasure: max, minScale: -1, maxScale: 1)
    }

    // MARK: - Cyclic quantities (angles, hue, phase)

    /// Wraps `number` into `[0, period)`: `wrapped(370, period: 360)` is
    /// `10`, `wrapped(-10, period: 360)` is `350`. A period that is not
    /// positive and finite, or a non-finite number, gives `NaN`.
    public static func wrapped(number: Double, period: Double) -> Double {
        guard period > 0, period.isFinite, number.isFinite else { return .nan }
        let result = number.truncatingRemainder(dividingBy: period)
        return result < 0 ? result + period : result
    }

    /// Wraps `number` into `[-period/2, period/2)`, so angles land in
    /// `[-180, 180)` degrees. Same invalid-input contract as
    /// ``wrapped(number:period:)``.
    public static func wrappedToSigned(number: Double, period: Double) -> Double {
        let wrapped = wrapped(number: number, period: period)
        guard !wrapped.isNaN else { return .nan }
        return wrapped >= period / 2 ? wrapped - period : wrapped
    }

    /// Angle in degrees wrapped to `[0, 360)`.
    public static func normalisedAngleDegrees(_ degrees: Double) -> Double {
        wrapped(number: degrees, period: 360)
    }

    /// Angle in degrees wrapped to `[-180, 180)` — the signed heading.
    public static func signedAngleDegrees(_ degrees: Double) -> Double {
        wrappedToSigned(number: degrees, period: 360)
    }

    /// Angle in radians wrapped to `[0, 2π)`.
    public static func normalisedAngleRadians(_ radians: Double) -> Double {
        wrapped(number: radians, period: 2 * Double.pi)
    }

    /// Shortest signed difference `to - from` for cyclic quantities, in
    /// `[-period/2, period/2)`: from 350° to 10° is `+20`, not `-340`.
    public static func cyclicDifference(from: Double, to: Double, period: Double) -> Double {
        wrappedToSigned(number: to - from, period: period)
    }

    // MARK: - Distribution functions

    /// Standard-normal CDF Φ(x), or `N(mean, sd²)` with parameters: the
    /// probability of a value at most `number`. A standard deviation that
    /// is not positive gives `NaN`; infinities saturate to `0`/`1`.
    public static func normalCDF(number: Double, mean: Double = 0, standardDeviation: Double = 1) -> Double {
        guard standardDeviation > 0, mean.isFinite, !number.isNaN else { return .nan }
        if number == .infinity { return 1 }
        if number == -.infinity { return 0 }
        guard standardDeviation.isFinite else { return 0.5 }
        return 0.5 * erfc(-(number - mean) / (standardDeviation * Double(2).squareRoot()))
    }

    /// Probit: inverse standard-normal CDF. `probit(0.975)` ≈ `1.96`.
    /// Probabilities outside the open interval `(0, 1)` give `NaN`
    /// (the endpoints would be infinite, and this library does not invent
    /// infinities); use ``quantileNormalisedToNormal(_:)`` for ranks.
    public static func probit(probability: Double) -> Double {
        guard probability > 0, probability < 1 else { return .nan }
        return inverseNormalCDF(probability)
    }

    /// Empirical CDF: fraction of `values` at most `number`, in `0...1`.
    /// Empty/non-finite collections and a `NaN` number give `NaN`.
    public static func empiricalCDF(_ values: [Double], at number: Double) -> Double {
        guard !values.isEmpty, values.allSatisfy(\.isFinite), !number.isNaN else { return .nan }
        return Double(values.count { $0 <= number }) / Double(values.count)
    }

    /// Quantile mapping (histogram matching): each value is replaced by
    /// the reference value at the same rank, so the result has the
    /// reference distribution's shape. Ties share their average rank.
    /// Empty gives `[]`; an empty/non-finite reference or non-finite
    /// values give all `NaN`.
    public static func quantileMapped(_ values: [Double], toReference reference: [Double]) -> [Double] {
        guard !values.isEmpty else { return [] }
        guard !reference.isEmpty, reference.allSatisfy(\.isFinite),
              values.allSatisfy(\.isFinite)
        else { return [Double](repeating: .nan, count: values.count) }
        let sortedReference = reference.sorted()
        // Average-rank plotting positions, matching quantileNormalisedToNormal.
        let order = values.indices.sorted { values[$0] < values[$1] }
        var result = [Double](repeating: 0, count: values.count)
        var start = 0
        while start < order.count {
            var end = start
            while end + 1 < order.count, values[order[end + 1]] == values[order[start]] { end += 1 }
            let averageRank = Double(start + end) / 2 + 1
            let probability = (averageRank - 0.5) / Double(values.count)
            let mapped = quantile(sorted: sortedReference, probability: probability)
            for index in start...end { result[order[index]] = mapped }
            start = end + 1
        }
        return result
    }

    /// Histogram equalisation: values are spread over `0...(levels-1)` by
    /// rank (image contrast), ties sharing a level. `levels` must be at
    /// least 2. Empty gives `[]`; non-finite values give all `NaN`.
    public static func histogramEqualised(_ values: [Double], levels: Int = 256) -> [Double] {
        guard levels >= 2 else { return [Double](repeating: .nan, count: values.count) }
        return rankNormalised(values).map { $0 * Double(levels - 1) }
    }

    /// Percentile contrast stretch: winsorise at the quantiles, then
    /// min-max to `0...1` — the image-processing name for
    /// ``winsorisedMinMaxNormalised(_:lowerQuantile:upperQuantile:)``.
    public static func contrastStretched(
        _ values: [Double], lowerQuantile: Double = 0.02, upperQuantile: Double = 0.98
    ) -> [Double] {
        winsorisedMinMaxNormalised(values, lowerQuantile: lowerQuantile, upperQuantile: upperQuantile)
    }

    // MARK: - Signed compressors

    /// `sign(x) * log1p(|x|)`: logarithmic compression that keeps zero,
    /// sign and negative values (unlike `log`). `NaN` stays `NaN`,
    /// infinities stay infinite.
    public static func signedLog1p(number: Double) -> Double {
        number < 0 ? -log1p(-number) : log1p(number)
    }

    /// `sign(x) * sqrt(|x|)`. Same contract as ``signedLog1p(number:)``.
    public static func signedSquareRoot(number: Double) -> Double {
        number < 0 ? -(-number).squareRoot() : number.squareRoot()
    }

    // MARK: - Weights, probabilities and sparse softmax

    /// Non-negative weights as probabilities summing to `1`. Negative,
    /// non-finite or all-zero weights give all `NaN` — there is no
    /// distribution to report. Empty gives `[]`.
    public static func probabilityNormalised(_ weights: [Double]) -> [Double] {
        guard !weights.isEmpty else { return [] }
        guard weights.allSatisfy({ $0 >= 0 && $0.isFinite }),
              let maximum = weights.max(), maximum > 0
        else { return [Double](repeating: .nan, count: weights.count) }
        let scaledSum = weights.reduce(0) { $0 + $1 / maximum }
        return weights.map { $0 / maximum / scaledSum }
    }

    /// Sparsemax: Euclidean projection of scores onto the probability
    /// simplex — like softmax, but small scores get exactly `0`.
    /// Empty gives `[]`; non-finite elements give all `NaN`.
    public static func sparsemax(_ values: [Double]) -> [Double] {
        guard !values.isEmpty else { return [] }
        guard values.allSatisfy(\.isFinite) else {
            return [Double](repeating: .nan, count: values.count)
        }
        let sorted = values.sorted(by: >)
        var cumulative = 0.0
        var support = 0
        for (index, value) in sorted.enumerated() {
            cumulative += value
            if 1 + Double(index + 1) * value > cumulative { support = index + 1 }
        }
        let threshold = (sorted.prefix(support).reduce(0, +) - 1) / Double(support)
        return values.map { max($0 - threshold, 0) }
    }

    /// Z-scores clipped to `[-limit, limit]`, so extreme outliers cannot
    /// dominate a model. A limit that is not positive gives all `NaN`;
    /// otherwise the ``zScoreNormalised(_:)`` contract applies.
    public static func clippedZScoreNormalised(_ values: [Double], limit: Double = 3) -> [Double] {
        guard limit > 0 else { return [Double](repeating: .nan, count: values.count) }
        return zScoreNormalised(values).map { min(max($0, -limit), limit) }
    }

    // MARK: - Signal levels (audio)

    /// Peak normalisation: scales so the largest absolute value is
    /// `targetPeak` (audio headroom). The zero signal stays zero.
    /// A target that is not positive and finite gives all `NaN`.
    public static func peakNormalised(_ values: [Double], targetPeak: Double = 1) -> [Double] {
        guard targetPeak > 0, targetPeak.isFinite else {
            return [Double](repeating: .nan, count: values.count)
        }
        return maxAbsNormalised(values).map { $0 * targetPeak }
    }

    /// Scales so the root-mean-square level is `targetRMS` (loudness).
    /// The zero signal stays zero; invalid targets give all `NaN`.
    public static func rmsNormalised(_ values: [Double], targetRMS: Double) -> [Double] {
        guard targetRMS > 0, targetRMS.isFinite else {
            return [Double](repeating: .nan, count: values.count)
        }
        guard !values.isEmpty else { return [] }
        guard values.allSatisfy(\.isFinite), let maximum = values.map(abs).max()
        else { return [Double](repeating: .nan, count: values.count) }
        guard maximum > 0 else { return values }
        let scaledRMS = (values.reduce(0) { let x = $1 / maximum; return $0 + x * x }
            / Double(values.count)).squareRoot()
        let factor = targetRMS / (maximum * scaledRMS)
        return values.map { $0 * factor }
    }

    // MARK: - Indexed series

    /// Rebases a series so element `baseIndex` reads `base` (index
    /// numbers: prices, KPIs). A zero/non-finite base element or index
    /// out of bounds gives all `NaN`. Empty gives `[]`.
    public static func indexed(_ values: [Double], baseIndex: Int = 0, base: Double = 100) -> [Double] {
        guard !values.isEmpty else { return [] }
        guard values.indices.contains(baseIndex), values[baseIndex] != 0,
              values.allSatisfy(\.isFinite), base.isFinite
        else { return [Double](repeating: .nan, count: values.count) }
        let factor = base / values[baseIndex]
        return values.map { $0 * factor }
    }

    // MARK: - ML norms beyond layer/batch

    /// RMSNorm per row: divides by the root-mean-square (no centring),
    /// times `gamma`, plus `beta`. Constant rows stay finite. Same
    /// invalid-matrix contract as ``layerNormalised(_:epsilon:gamma:beta:)``.
    public static func rmsNormalisedRows(
        _ rows: [[Double]], epsilon: Double = 1e-5, gamma: Double = 1, beta: Double = 0
    ) -> [[Double]] {
        guard epsilon.isFinite, epsilon >= 0, gamma.isFinite, beta.isFinite,
              rows.allSatisfy({ row in row.allSatisfy(\.isFinite) })
        else { return rows.map { [Double](repeating: .nan, count: $0.count) } }
        return rows.map { row in
            guard !row.isEmpty else { return [] }
            let meanSquare = row.reduce(0) { $0 + $1 * $1 } / Double(row.count)
            let factor = gamma / (meanSquare + epsilon).squareRoot()
            return row.map { $0 * factor + beta }
        }
    }

    /// Instance normalisation: each row (channel) by its own mean and
    /// variance — ``layerNormalised(_:epsilon:gamma:beta:)`` under its
    /// computer-vision name.
    public static func instanceNormalised(
        _ rows: [[Double]], epsilon: Double = 1e-5, gamma: Double = 1, beta: Double = 0
    ) -> [[Double]] {
        layerNormalised(rows, epsilon: epsilon, gamma: gamma, beta: beta)
    }

    /// Group normalisation: each row is split into `groups` contiguous
    /// groups, each normalised by its own mean/variance. The row length
    /// must divide by `groups`; otherwise (and for invalid parameters or
    /// non-finite elements) the result is same-shaped `NaN`s.
    public static func groupNormalised(
        _ rows: [[Double]], groups: Int, epsilon: Double = 1e-5,
        gamma: Double = 1, beta: Double = 0
    ) -> [[Double]] {
        let invalid = rows.map { [Double](repeating: .nan, count: $0.count) }
        guard groups > 0, epsilon.isFinite, epsilon >= 0, gamma.isFinite, beta.isFinite,
              rows.allSatisfy({ $0.count % groups == 0 && $0.allSatisfy(\.isFinite) })
        else { return invalid }
        return rows.map { row in
            guard !row.isEmpty else { return [] }
            let size = row.count / groups
            var result = [Double](repeating: 0, count: row.count)
            for group in 0..<groups {
                let slice = Array(row[group * size..<(group + 1) * size])
                let mean = slice.reduce(0, +) / Double(size)
                let variance = slice.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(size)
                let factor = gamma / (variance + epsilon).squareRoot()
                for index in 0..<size {
                    result[group * size + index] = (slice[index] - mean) * factor + beta
                }
            }
            return result
        }
    }
}

/// Fitted quantile scaler: learns the training distribution and maps new
/// values to uniform `0...1` (or normal scores) by interpolated rank,
/// with an inverse. Fitting empty/non-finite data fails with `nil`.
public struct QuantileScaler: Sendable, Equatable, Codable {
    /// Sorted training values.
    public let sortedTrainingValues: [Double]

    public init?(fitting values: [Double]) {
        guard !values.isEmpty, values.allSatisfy(\.isFinite) else { return nil }
        sortedTrainingValues = values.sorted()
    }

    /// Uniform transform: interpolated empirical CDF with plotting
    /// positions `(rank - 0.5) / n`, clamped to the training extremes'
    /// positions — new extremes do not extrapolate past them.
    public func transform(_ number: Double) -> Double {
        // Guard also covers values decoded from Codable, which bypass
        // the failable init: empty/non-finite training data is NaN,
        // never a trap.
        guard !number.isNaN, !sortedTrainingValues.isEmpty,
              sortedTrainingValues.allSatisfy(\.isFinite) else { return .nan }
        let values = sortedTrainingValues
        let n = Double(values.count)
        if number <= values[0] { return 0.5 / n }
        if number >= values[values.count - 1] { return (n - 0.5) / n }
        let upper = values.firstIndex { $0 >= number }!
        let lower = upper - 1
        let fraction = (number - values[lower]) / (values[upper] - values[lower])
        return (Double(lower) + fraction + 0.5) / n
    }

    public func transform(_ values: [Double]) -> [Double] { values.map(transform) }

    /// Normal-scores transform: ``transform(_:)`` through the probit.
    public func transformToNormal(_ number: Double) -> Double {
        Normalisation.probit(probability: transform(number))
    }

    /// Inverse of ``transform(_:)`` by quantile interpolation.
    /// Probabilities outside `0...1` give `NaN`.
    public func inverseTransform(_ probability: Double) -> Double {
        Normalisation.quantile(sortedTrainingValues, probability: probability)
    }

    public func inverseTransform(_ probabilities: [Double]) -> [Double] {
        probabilities.map(inverseTransform)
    }
}
