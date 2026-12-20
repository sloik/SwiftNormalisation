import Foundation
#if canImport(Dispatch)
import Dispatch
#endif

/// Configuration, statistics, streaming, grouped, inverse, fitted-scaler,
/// `Float`/SIMD, in-place and extra normalisation variants.
///
/// The base methods in `SwiftNormalisation.swift` keep their original
/// contracts. Everything here is additive: a configured variant states its
/// extra parameter or policy explicitly, and invalid parameters follow the
/// same house rule — `NaN` (or all-`NaN`), never a silently invented value.
extension Normalisation {

    // MARK: - Policies and execution

    /// What a collection method should do with `NaN` elements.
    /// Infinite elements are never ignored or imputed: they still make the
    /// whole result `NaN`, because the range/spread is then not finite.
    public enum NaNPolicy: Sendable {
        /// Original contract: any `NaN` makes every element `NaN`.
        case propagate
        /// Statistics use the finite elements; `NaN` stays `NaN`.
        case ignore
        /// `NaN` is replaced by the mean of the finite elements first.
        case imputeMean
        /// `NaN` is replaced by the median of the finite elements first.
        case imputeMedian
    }

    /// Population (`/ n`) or sample (`/ (n - 1)`) dispersion.
    public enum Dispersion: Sendable {
        case population
        case sample
    }

    /// Serial or parallel execution with a caller-chosen threshold,
    /// instead of the fixed ``parallelThreshold``.
    public enum Execution: Sendable {
        case serial
        /// `workers: 0` uses the active processor count. Collections
        /// smaller than `threshold` run serially.
        case parallel(workers: Int = 0, threshold: Int = 16_384)
    }

    // MARK: - Parameterised scalar methods

    /// Logistic sigmoid with steepness `k` and centre `x0`:
    /// `1 / (1 + exp(-k (x - x0)))`. `steepness` must be finite;
    /// a negative steepness reverses the curve. At `number == center`
    /// the result is `0.5` for any finite steepness.
    public static func sigmoid(number: Double, steepness: Double, center: Double = 0) -> Double {
        guard steepness.isFinite, center.isFinite else { return .nan }
        return sigmoid(number: steepness * (number - center))
    }

    /// Alias for the parameterised ``sigmoid(number:steepness:center:)``.
    public static func logistic(number: Double, steepness: Double = 1, center: Double = 0) -> Double {
        sigmoid(number: number, steepness: steepness, center: center)
    }

    /// Softmax with temperature: `softmax(x / temperature)`.
    /// Temperature below 1 sharpens, above 1 flattens; it must be
    /// positive and finite, otherwise every element is `NaN`.
    public static func softmax(_ values: [Double], temperature: Double) -> [Double] {
        guard temperature > 0, temperature.isFinite else { return nanArray2(values.count) }
        return softmax(values.map { $0 / temperature })
    }

    /// Log-softmax with temperature; see ``softmax(_:temperature:)``.
    public static func logSoftmax(_ values: [Double], temperature: Double) -> [Double] {
        guard temperature > 0, temperature.isFinite else { return nanArray2(values.count) }
        return logSoftmax(values.map { $0 / temperature })
    }

    /// Signed power transform `sign(x) * |x|^exponent`, for pulling in
    /// (`exponent < 1`) or stretching (`exponent > 1`) both tails.
    /// `exponent` must be positive and finite.
    public static func signedPower(number: Double, exponent: Double) -> Double {
        guard exponent > 0, exponent.isFinite, number.isFinite else { return .nan }
        return number < 0 ? -pow(-number, exponent) : pow(number, exponent)
    }

    /// ``signedPower(number:exponent:)`` over a collection.
    public static func signedPowerNormalised(_ values: [Double], exponent: Double) -> [Double] {
        guard exponent > 0, exponent.isFinite, values.allSatisfy(\.isFinite)
        else { return values.isEmpty ? [] : nanArray2(values.count) }
        return values.map { signedPower(number: $0, exponent: exponent) }
    }

    // MARK: - Statistics helpers

    /// Arithmetic mean; `NaN` for empty or non-finite input.
    public static func mean(_ values: [Double]) -> Double {
        guard !values.isEmpty, values.allSatisfy(\.isFinite) else { return .nan }
        return values.reduce(0, +) / Double(values.count)
    }

    /// Median (the 0.5 quantile); `NaN` for empty/non-finite input.
    public static func median(_ values: [Double]) -> Double {
        quantile(values, probability: 0.5)
    }

    /// Variance with population or sample denominator. Sample variance
    /// needs at least two elements.
    public static func variance(_ values: [Double], dispersion: Dispersion = .population) -> Double {
        guard values.allSatisfy(\.isFinite) else { return .nan }
        let denominator: Double
        switch dispersion {
        case .population:
            guard !values.isEmpty else { return .nan }
            denominator = Double(values.count)
        case .sample:
            guard values.count > 1 else { return .nan }
            denominator = Double(values.count - 1)
        }
        let centre = mean(values)
        return values.reduce(0) { $0 + ($1 - centre) * ($1 - centre) } / denominator
    }

    /// Standard deviation; see ``variance(_:dispersion:)``.
    public static func standardDeviation(
        _ values: [Double], dispersion: Dispersion = .population
    ) -> Double {
        variance(values, dispersion: dispersion).squareRoot()
    }

    /// Interquartile range `q3 - q1`; `NaN` for empty/non-finite input.
    public static func interquartileRange(_ values: [Double]) -> Double {
        quantile(values, probability: 0.75) - quantile(values, probability: 0.25)
    }

    /// Median absolute deviation from the median. Multiply by about
    /// 1.4826 to estimate the standard deviation of normal data.
    public static func medianAbsoluteDeviation(_ values: [Double]) -> Double {
        let centre = median(values)
        guard centre.isFinite else { return .nan }
        return median(values.map { abs($0 - centre) })
    }

    /// Mean after trimming `trimmingProportion` (0..<0.5) from each tail.
    public static func trimmedMean(_ values: [Double], trimmingProportion: Double = 0.1) -> Double {
        guard trimmingProportion >= 0, trimmingProportion < 0.5,
              !values.isEmpty, values.allSatisfy(\.isFinite)
        else { return .nan }
        let sorted = values.sorted()
        let trim = Int((trimmingProportion * Double(sorted.count)).rounded(.down))
        let kept = sorted[trim..<(sorted.count - trim)]
        guard !kept.isEmpty else { return .nan }
        return kept.reduce(0, +) / Double(kept.count)
    }

    /// Midrange `(min + max) / 2`; `NaN` for empty/non-finite input.
    public static func midrange(_ values: [Double]) -> Double {
        guard let lowest = values.min(), let highest = values.max(),
              values.allSatisfy(\.isFinite)
        else { return .nan }
        return lowest / 2 + highest / 2
    }

    // MARK: - Configured collection methods

    /// Z-score normalisation with population (default) or sample
    /// standard deviation. Sample dispersion needs at least two
    /// elements and scales the population result by `sqrt((n-1)/n)`.
    public static func zScoreNormalised(
        _ values: [Double], dispersion: Dispersion
    ) -> [Double] {
        switch dispersion {
        case .population:
            return zScoreNormalised(values)
        case .sample:
            guard values.count > 1 else { return nanArray2(values.count) }
            let factor = (Double(values.count - 1) / Double(values.count)).squareRoot()
            return zScoreNormalised(values).map { $0 * factor }
        }
    }

    /// Robust normalisation with caller-chosen scale quantiles:
    /// `(x - median) / (q(upper) - q(lower))`. The default
    /// 0.25/0.75 is ``robustNormalised(_:)``.
    public static func robustNormalised(
        _ values: [Double], lowerQuantile: Double, upperQuantile: Double
    ) -> [Double] {
        guard lowerQuantile >= 0, upperQuantile <= 1, lowerQuantile < upperQuantile
        else { return values.isEmpty ? [] : nanArray2(values.count) }
        let centre = median(values)
        let spread = quantile(values, probability: upperQuantile)
            - quantile(values, probability: lowerQuantile)
        guard centre.isFinite, spread > 0 else {
            return values.isEmpty ? [] : nanArray2(values.count)
        }
        return values.map { ($0 - centre) / spread }
    }

    /// Median/MAD normalisation: `(x - median) / (1.4826 * MAD)`, so
    /// the scale estimates the standard deviation for normal data.
    /// `consistencyConstant` must be positive and finite; zero MAD
    /// (at least half the values equal) gives all `NaN`.
    public static func madNormalised(
        _ values: [Double], consistencyConstant: Double = 1.4826
    ) -> [Double] {
        guard consistencyConstant > 0, consistencyConstant.isFinite
        else { return values.isEmpty ? [] : nanArray2(values.count) }
        let centre = median(values)
        let spread = consistencyConstant * medianAbsoluteDeviation(values)
        guard centre.isFinite, spread > 0 else {
            return values.isEmpty ? [] : nanArray2(values.count)
        }
        return values.map { ($0 - centre) / spread }
    }

    /// Replaces `NaN` elements according to `policy` (`.ignore` and
    /// `.propagate` return the input unchanged). With no finite
    /// elements there is nothing to impute from, so `NaN`s stay.
    public static func imputed(_ values: [Double], policy: NaNPolicy) -> [Double] {
        let finite = values.filter(\.isFinite)
        guard !finite.isEmpty else { return values }
        let fill: Double
        switch policy {
        case .propagate, .ignore: return values
        case .imputeMean: fill = mean(finite)
        case .imputeMedian: fill = median(finite)
        }
        return values.map { $0.isNaN ? fill : $0 }
    }

    /// Min-max normalisation with an explicit ``NaNPolicy``.
    public static func minMaxNormalised(_ values: [Double], nanPolicy: NaNPolicy) -> [Double] {
        withNaNPolicy(values, nanPolicy) { minMaxNormalised($0) }
    }

    /// Z-score normalisation with an explicit ``NaNPolicy`` and dispersion.
    public static func zScoreNormalised(
        _ values: [Double], nanPolicy: NaNPolicy, dispersion: Dispersion = .population
    ) -> [Double] {
        withNaNPolicy(values, nanPolicy) { zScoreNormalised($0, dispersion: dispersion) }
    }

    /// Robust normalisation with an explicit ``NaNPolicy``.
    public static func robustNormalised(_ values: [Double], nanPolicy: NaNPolicy) -> [Double] {
        withNaNPolicy(values, nanPolicy) { robustNormalised($0) }
    }

    private static func withNaNPolicy(
        _ values: [Double], _ policy: NaNPolicy,
        _ transform: ([Double]) -> [Double]
    ) -> [Double] {
        if values.contains(where: { $0.isInfinite }) { return nanArray2(values.count) }
        switch policy {
        case .propagate:
            return transform(values)
        case .imputeMean, .imputeMedian:
            return transform(imputed(values, policy: policy))
        case .ignore:
            let finiteIndices = values.indices.filter { values[$0].isFinite }
            guard !finiteIndices.isEmpty else { return values }
            let transformed = transform(finiteIndices.map { values[$0] })
            var output = nanArray2(values.count)
            for (position, index) in finiteIndices.enumerated() {
                output[index] = transformed[position]
            }
            return output
        }
    }

    // MARK: - More collection normalisations

    /// Divides by the Lp norm for any finite `p > 0`
    /// (`p = 1` is ``l1Normalised``, `p = 2` is ``l2Normalised``,
    /// `p = .infinity` is ``maxAbsNormalised``). The zero vector stays
    /// zero; non-finite elements or invalid `p` give all `NaN`.
    public static func lpNormalised(_ values: [Double], p: Double) -> [Double] {
        if p == .infinity { return maxAbsNormalised(values) }
        guard p > 0, p.isFinite, values.allSatisfy(\.isFinite)
        else { return values.isEmpty ? [] : nanArray2(values.count) }
        guard let scale = values.map({ abs($0) }).max(), scale > 0 else { return values }
        let scaledNorm = pow(values.reduce(0) { $0 + pow(abs($1 / scale), p) }, 1 / p)
        return values.map { $0 / (scale * scaledNorm) }
    }

    /// Divides by the root-mean-square, so the result has RMS 1
    /// (the scale used by RMSNorm in ML). Zero vector stays zero.
    public static func rmsNormalised(_ values: [Double]) -> [Double] {
        guard values.allSatisfy(\.isFinite)
        else { return values.isEmpty ? [] : nanArray2(values.count) }
        guard let scale = values.map({ abs($0) }).max(), scale > 0 else { return values }
        let scaledRMS = (values.reduce(0) { let x = $1 / scale; return $0 + x * x }
            / Double(values.count)).squareRoot()
        return values.map { $0 / (scale * scaledRMS) }
    }

    /// Subtracts the mean, without scaling.
    public static func meanCentred(_ values: [Double]) -> [Double] {
        let centre = mean(values)
        guard centre.isFinite else { return values.isEmpty ? [] : nanArray2(values.count) }
        return values.map { $0 - centre }
    }

    /// Pareto scaling `(x - mean) / sqrt(sd)`: a compromise between
    /// mean-centring and z-score, common in metabolomics. Constant or
    /// non-finite input gives all `NaN`.
    public static func paretoScaled(_ values: [Double]) -> [Double] {
        let centre = mean(values)
        let spread = standardDeviation(values)
        guard centre.isFinite, spread > 0 else {
            return values.isEmpty ? [] : nanArray2(values.count)
        }
        return values.map { ($0 - centre) / spread.squareRoot() }
    }

    /// Vast scaling `(x - mean) / sd * (mean / sd)`: Pareto's sibling
    /// that also weights by relative variability. Needs a non-zero mean.
    public static func vastScaled(_ values: [Double]) -> [Double] {
        let centre = mean(values)
        let spread = standardDeviation(values)
        guard centre.isFinite, centre != 0, spread > 0 else {
            return values.isEmpty ? [] : nanArray2(values.count)
        }
        let factor = centre / (spread * spread)
        return values.map { ($0 - centre) * factor }
    }

    /// Divides by the range `max - min`, without shifting: differences
    /// of 1 in the result span the whole original range.
    public static func rangeScaled(_ values: [Double]) -> [Double] {
        guard let lowest = values.min(), let highest = values.max(),
              values.allSatisfy(\.isFinite), highest > lowest
        else { return values.isEmpty ? [] : nanArray2(values.count) }
        return values.map { $0 / (highest - lowest) }
    }

    // MARK: - Automatic power-transform lambda

    /// Estimates the Box-Cox lambda that makes positive data most
    /// normal, by maximising the profile log-likelihood over
    /// `searchRange` (golden-section search). `NaN` for empty,
    /// non-positive or non-finite data, or an invalid range.
    public static func estimatedBoxCoxLambda(
        _ values: [Double], searchRange: ClosedRange<Double> = -2...2
    ) -> Double {
        guard !values.isEmpty, values.allSatisfy({ $0 > 0 && $0.isFinite }),
              searchRange.lowerBound.isFinite, searchRange.upperBound.isFinite,
              searchRange.lowerBound < searchRange.upperBound
        else { return .nan }
        let logSum = values.reduce(0) { $0 + log($1) }
        return maximisingLambda(searchRange) { lambda in
            let transformed = values.map { boxCox(number: $0, lambda: lambda) }
            let variance = variance(transformed)
            guard variance > 0 else { return -.infinity }
            return -Double(values.count) / 2 * log(variance) + (lambda - 1) * logSum
        }
    }

    /// Estimates the Yeo-Johnson lambda by profile log-likelihood;
    /// see ``estimatedBoxCoxLambda(_:searchRange:)``. Any finite data.
    public static func estimatedYeoJohnsonLambda(
        _ values: [Double], searchRange: ClosedRange<Double> = -2...2
    ) -> Double {
        guard !values.isEmpty, values.allSatisfy(\.isFinite),
              searchRange.lowerBound.isFinite, searchRange.upperBound.isFinite,
              searchRange.lowerBound < searchRange.upperBound
        else { return .nan }
        let jacobian = values.reduce(0) {
            $0 + ($1 >= 0 ? log1p($1) : -log1p(-$1))
        }
        return maximisingLambda(searchRange) { lambda in
            let transformed = values.map { yeoJohnson(number: $0, lambda: lambda) }
            let variance = variance(transformed)
            guard variance > 0 else { return -.infinity }
            return -Double(values.count) / 2 * log(variance) + (lambda - 1) * jacobian
        }
    }

    /// Box-Cox with the estimated lambda, returned alongside so the
    /// transform can be inverted or reused on new data.
    public static func boxCoxAutoNormalised(
        _ values: [Double]
    ) -> (values: [Double], lambda: Double) {
        let lambda = estimatedBoxCoxLambda(values)
        guard lambda.isFinite else { return (nanArray2(values.count), .nan) }
        return (boxCoxNormalised(values, lambda: lambda), lambda)
    }

    /// Yeo-Johnson with the estimated lambda; see
    /// ``boxCoxAutoNormalised(_:)``.
    public static func yeoJohnsonAutoNormalised(
        _ values: [Double]
    ) -> (values: [Double], lambda: Double) {
        let lambda = estimatedYeoJohnsonLambda(values)
        guard lambda.isFinite else { return (nanArray2(values.count), .nan) }
        return (yeoJohnsonNormalised(values, lambda: lambda), lambda)
    }

    private static func maximisingLambda(
        _ range: ClosedRange<Double>, _ logLikelihood: (Double) -> Double
    ) -> Double {
        var low = range.lowerBound
        var high = range.upperBound
        let ratio = (5.0.squareRoot() - 1) / 2
        var innerLow = high - ratio * (high - low)
        var innerHigh = low + ratio * (high - low)
        var valueLow = logLikelihood(innerLow)
        var valueHigh = logLikelihood(innerHigh)
        for _ in 0..<200 where high - low > 1e-10 {
            if valueLow < valueHigh {
                low = innerLow
                innerLow = innerHigh
                valueLow = valueHigh
                innerHigh = low + ratio * (high - low)
                valueHigh = logLikelihood(innerHigh)
            } else {
                high = innerHigh
                innerHigh = innerLow
                valueHigh = valueLow
                innerLow = high - ratio * (high - low)
                valueLow = logLikelihood(innerLow)
            }
        }
        return (low + high) / 2
    }

    // MARK: - Inverse transforms

    /// Inverse of ``scale(number:minMeasure:maxMeasure:minScale:maxScale:)``:
    /// maps a scaled value back to the measure range.
    public static func inverseScale(
        number: Double, minMeasure: Double, maxMeasure: Double,
        minScale: Double, maxScale: Double
    ) -> Double {
        scale(number: number, minMeasure: minScale, maxMeasure: maxScale,
              minScale: minMeasure, maxScale: maxMeasure)
    }

    /// Inverse of ``zScore(number:mean:standardDeviation:)``.
    public static func inverseZScore(
        number: Double, mean: Double, standardDeviation: Double
    ) -> Double {
        guard standardDeviation > 0 else { return .nan }
        return number * standardDeviation + mean
    }

    /// Logit, the inverse sigmoid: `log(p / (1 - p))`.
    /// `p` outside `0...1` (or `NaN`) gives `NaN`; the endpoints
    /// give `-inf`/`+inf`.
    public static func logit(probability: Double) -> Double {
        guard probability >= 0, probability <= 1 else { return .nan }
        return log(probability / (1 - probability))
    }

    /// Alias for ``logit(probability:)``.
    public static func inverseSigmoid(probability: Double) -> Double {
        logit(probability: probability)
    }

    /// Inverse of ``boxCox(number:lambda:)``. Results that would need
    /// a non-positive base give `NaN`.
    public static func inverseBoxCox(number: Double, lambda: Double) -> Double {
        guard number.isFinite, lambda.isFinite else { return .nan }
        if lambda == 0 { return exp(number) }
        let base = lambda * number + 1
        guard base > 0 else { return .nan }
        return pow(base, 1 / lambda)
    }

    /// Inverse of ``yeoJohnson(number:lambda:)``.
    public static func inverseYeoJohnson(number: Double, lambda: Double) -> Double {
        guard number.isFinite, lambda.isFinite else { return .nan }
        if number >= 0 {
            if lambda == 0 { return expm1(number) }
            let base = lambda * number + 1
            guard base > 0 else { return .nan }
            return pow(base, 1 / lambda) - 1
        }
        if lambda == 2 { return -expm1(-number) }
        let base = 1 - (2 - lambda) * number
        guard base > 0 else { return .nan }
        return 1 - pow(base, 1 / (2 - lambda))
    }

    /// Inverse of ``softsign(number:)``: `y / (1 - |y|)`, `|y| < 1`.
    public static func inverseSoftsign(number: Double) -> Double {
        guard abs(number) < 1 else { return .nan }
        return number / (1 - abs(number))
    }

    /// Inverse of ``tanh(number:)`` (atanh), `|y| < 1`.
    public static func inverseTanh(number: Double) -> Double {
        guard abs(number) < 1 else { return .nan }
        return 0.5 * log((1 + number) / (1 - number))
    }

    // MARK: - Grouped and matrix normalisation

    /// Normalises each group separately: elements sharing a key are
    /// transformed together, order is preserved. This is the
    /// per-group version of any collection method.
    public static func normaliseByGroup<Key: Hashable>(
        _ values: [Double], by keys: [Key],
        using transform: ([Double]) -> [Double]
    ) -> [Double] {
        guard values.count == keys.count else { return nanArray2(values.count) }
        var groups: [Key: [Int]] = [:]
        for (index, key) in keys.enumerated() { groups[key, default: []].append(index) }
        var output = nanArray2(values.count)
        for indices in groups.values {
            let transformed = transform(indices.map { values[$0] })
            guard transformed.count == indices.count else { return nanArray2(values.count) }
            for (position, index) in indices.enumerated() {
                output[index] = transformed[position]
            }
        }
        return output
    }

    /// Min-max normalisation within each group.
    public static func minMaxNormalisedByGroup<Key: Hashable>(
        _ values: [Double], by keys: [Key]
    ) -> [Double] {
        normaliseByGroup(values, by: keys, using: minMaxNormalised)
    }

    /// Z-score normalisation within each group.
    public static func zScoreNormalisedByGroup<Key: Hashable>(
        _ values: [Double], by keys: [Key]
    ) -> [Double] {
        normaliseByGroup(values, by: keys, using: zScoreNormalised)
    }

    /// Applies a collection transform to each row. Ragged rows are
    /// transformed as they are.
    public static func normaliseRows(
        _ rows: [[Double]], using transform: ([Double]) -> [Double]
    ) -> [[Double]] {
        rows.map(transform)
    }

    /// Applies a collection transform to each column. Ragged rows
    /// give a same-shaped all-`NaN` result.
    public static func normaliseColumns(
        _ rows: [[Double]], using transform: ([Double]) -> [Double]
    ) -> [[Double]] {
        guard let columns = rows.first?.count else { return rows }
        guard rows.allSatisfy({ $0.count == columns }) else {
            return rows.map { [Double](repeating: .nan, count: $0.count) }
        }
        var output = rows
        for column in 0..<columns {
            let transformed = transform(rows.map { $0[column] })
            guard transformed.count == rows.count else {
                return rows.map { [Double](repeating: .nan, count: $0.count) }
            }
            for row in rows.indices { output[row][column] = transformed[row] }
        }
        return output
    }

    /// Min-max normalisation per column (per feature).
    public static func minMaxNormalisedColumns(_ rows: [[Double]]) -> [[Double]] {
        normaliseColumns(rows, using: minMaxNormalised)
    }

    /// Z-score normalisation per column (per feature).
    public static func zScoreNormalisedColumns(_ rows: [[Double]]) -> [[Double]] {
        normaliseColumns(rows, using: zScoreNormalised)
    }

    // MARK: - In-place variants

    /// In-place versions of the collection methods, for callers who
    /// own the buffer and want to avoid a second allocation. These
    /// are the serial forms of the true in-place variants in
    /// `MemoryAwareNormalisations.swift` — they overwrite the
    /// caller's buffer without allocating an output array (robust
    /// still uses a sorted scratch copy; see there). Pass an
    /// ``Execution`` to the `…InPlace(_:execution:)` forms for the
    /// parallel chunked versions.
    public static func minMaxNormaliseInPlace(_ values: inout [Double]) {
        minMaxNormaliseInPlace(&values, execution: .serial)
    }
    public static func zScoreNormaliseInPlace(_ values: inout [Double]) {
        zScoreNormaliseInPlace(&values, execution: .serial)
    }
    public static func robustNormaliseInPlace(_ values: inout [Double]) {
        robustNormaliseInPlace(&values, execution: .serial)
    }
    public static func l1NormaliseInPlace(_ values: inout [Double]) {
        l1NormaliseInPlace(&values, execution: .serial)
    }
    public static func l2NormaliseInPlace(_ values: inout [Double]) {
        l2NormaliseInPlace(&values, execution: .serial)
    }
    public static func softmaxInPlace(_ values: inout [Double]) {
        softmaxInPlace(&values, execution: .serial)
    }
    public static func sigmoidInPlace(_ values: inout [Double]) {
        sigmoidInPlace(&values, execution: .serial)
    }

    // MARK: - Execution-configured variants

    /// Elementwise map honouring an ``Execution`` configuration.
    public static func map(
        _ values: [Double], execution: Execution,
        _ transform: @escaping (Double) -> Double
    ) -> [Double] {
        switch execution {
        case .serial:
            return values.map(transform)
        case .parallel(let workers, let threshold):
            guard values.count >= max(threshold, 1) else { return values.map(transform) }
            return parallelMapConfigured(values, workers: workers, transform)
        }
    }

    /// Sigmoid over a collection with an ``Execution`` configuration.
    public static func sigmoid(_ values: [Double], execution: Execution) -> [Double] {
        map(values, execution: execution) { sigmoid(number: $0) }
    }

    /// Min-max normalisation with an ``Execution`` configuration:
    /// the parallel path is used only at or above the threshold.
    public static func minMaxNormalised(_ values: [Double], execution: Execution) -> [Double] {
        switch execution {
        case .serial:
            return minMaxNormalised(values)
        case .parallel(let workers, let threshold):
            guard values.count >= max(threshold, 1) else { return minMaxNormalised(values) }
            return parallelMinMaxNormalised(values, workers: workers)
        }
    }

    /// Z-score normalisation with an ``Execution`` configuration.
    public static func zScoreNormalised(_ values: [Double], execution: Execution) -> [Double] {
        switch execution {
        case .serial:
            return zScoreNormalised(values)
        case .parallel(let workers, let threshold):
            guard values.count >= max(threshold, 1) else { return zScoreNormalised(values) }
            return parallelZScoreNormalised(values, workers: workers)
        }
    }

    private static func parallelMapConfigured(
        _ values: [Double], workers: Int, _ transform: @escaping (Double) -> Double
    ) -> [Double] {
        let degree = workers > 0 ? workers : ProcessInfo.processInfo.activeProcessorCount
        let chunkCount = min(max(degree, 1) * 4, max(values.count / 4096, 1))
        guard chunkCount > 1 else { return values.map(transform) }
        let chunkSize = (values.count + chunkCount - 1) / chunkCount
        let ranges = stride(from: 0, to: values.count, by: chunkSize).map {
            $0..<min($0 + chunkSize, values.count)
        }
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

    // MARK: - Float and SIMD variants

    /// `Float` version of ``scale(number:minMeasure:maxMeasure:minScale:maxScale:)``,
    /// computed in `Double` and rounded back, so the contract matches.
    public static func scaleFloat(
        number: Float, minMeasure: Float, maxMeasure: Float,
        minScale: Float, maxScale: Float
    ) -> Float {
        Float(scale(number: Double(number), minMeasure: Double(minMeasure),
                    maxMeasure: Double(maxMeasure), minScale: Double(minScale),
                    maxScale: Double(maxScale)))
    }

    /// `Float` sigmoid; see ``sigmoid(number:)``.
    public static func sigmoidFloat(number: Float) -> Float {
        Float(sigmoid(number: Double(number)))
    }

    /// `Float` z-score; see ``zScore(number:mean:standardDeviation:)``.
    public static func zScoreFloat(number: Float, mean: Float, standardDeviation: Float) -> Float {
        Float(zScore(number: Double(number), mean: Double(mean),
                     standardDeviation: Double(standardDeviation)))
    }

    /// `Float` min-max normalisation, computed in `Double`.
    public static func minMaxNormalisedFloat(_ values: [Float]) -> [Float] {
        minMaxNormalised(values.map(Double.init)).map(Float.init)
    }

    /// `Float` z-score normalisation, computed in `Double`.
    public static func zScoreNormalisedFloat(_ values: [Float]) -> [Float] {
        zScoreNormalised(values.map(Double.init)).map(Float.init)
    }

    /// `Float` softmax, computed in `Double`.
    public static func softmaxFloat(_ values: [Float]) -> [Float] {
        softmax(values.map(Double.init)).map(Float.init)
    }

    /// SIMD linear scaling of four lanes at once, same formula and
    /// degenerate-range contract as the scalar ``scale``.
    public static func scale(
        _ numbers: SIMD4<Double>, minMeasure: Double, maxMeasure: Double,
        minScale: Double, maxScale: Double
    ) -> SIMD4<Double> {
        if minScale == maxScale { return SIMD4(repeating: minScale) }
        if minMeasure == maxMeasure { return SIMD4(repeating: .nan) }
        let factor = (maxScale - minScale) / (maxMeasure - minMeasure)
        return (numbers - minMeasure) * factor + minScale
    }

    /// SIMD sigmoid of four lanes; each lane matches the scalar version.
    public static func sigmoid(_ numbers: SIMD4<Double>) -> SIMD4<Double> {
        SIMD4(sigmoid(number: numbers.x), sigmoid(number: numbers.y),
              sigmoid(number: numbers.z), sigmoid(number: numbers.w))
    }

    fileprivate static func nanArray2(_ count: Int) -> [Double] {
        [Double](repeating: .nan, count: count)
    }
}

// MARK: - Fitted scalers (fit once, transform many times)

/// A scaler fitted on training data, then applied to new data with
/// the *training* statistics — the sklearn pattern. Fitting fails
/// (`nil`) on empty, non-finite or degenerate data instead of
/// inventing statistics.
public struct MinMaxScaler: Sendable, Equatable, Codable {
    public let minimum: Double
    public let maximum: Double
    public let outputMinimum: Double
    public let outputMaximum: Double

    public init?(fitting values: [Double], outputRange: ClosedRange<Double> = 0...1) {
        guard let lowest = values.min(), let highest = values.max(),
              values.allSatisfy(\.isFinite), highest > lowest,
              outputRange.lowerBound.isFinite, outputRange.upperBound.isFinite
        else { return nil }
        minimum = lowest
        maximum = highest
        outputMinimum = outputRange.lowerBound
        outputMaximum = outputRange.upperBound
    }

    public func transform(_ number: Double) -> Double {
        Normalisation.scale(number: number, minMeasure: minimum, maxMeasure: maximum,
                            minScale: outputMinimum, maxScale: outputMaximum)
    }
    public func transform(_ values: [Double]) -> [Double] { values.map(transform) }
    public func inverseTransform(_ number: Double) -> Double {
        Normalisation.inverseScale(number: number, minMeasure: minimum, maxMeasure: maximum,
                                   minScale: outputMinimum, maxScale: outputMaximum)
    }
    public func inverseTransform(_ values: [Double]) -> [Double] { values.map(inverseTransform) }
}

/// Fitted mean/standard-deviation scaler; see ``MinMaxScaler``.
public struct StandardScaler: Sendable, Equatable, Codable {
    public let mean: Double
    public let standardDeviation: Double

    public init?(fitting values: [Double],
                 dispersion: Normalisation.Dispersion = .population) {
        let centre = Normalisation.mean(values)
        let spread = Normalisation.standardDeviation(values, dispersion: dispersion)
        guard centre.isFinite, spread > 0 else { return nil }
        mean = centre
        standardDeviation = spread
    }

    public func transform(_ number: Double) -> Double {
        Normalisation.zScore(number: number, mean: mean, standardDeviation: standardDeviation)
    }
    public func transform(_ values: [Double]) -> [Double] { values.map(transform) }
    public func inverseTransform(_ number: Double) -> Double {
        Normalisation.inverseZScore(number: number, mean: mean,
                                    standardDeviation: standardDeviation)
    }
    public func inverseTransform(_ values: [Double]) -> [Double] { values.map(inverseTransform) }
}

/// Fitted median/IQR scaler; see ``MinMaxScaler``.
public struct RobustScaler: Sendable, Equatable, Codable {
    public let median: Double
    public let interquartileRange: Double

    public init?(fitting values: [Double]) {
        let centre = Normalisation.median(values)
        let spread = Normalisation.interquartileRange(values)
        guard centre.isFinite, spread > 0 else { return nil }
        median = centre
        interquartileRange = spread
    }

    public func transform(_ number: Double) -> Double {
        Normalisation.robustScale(number: number, median: median,
                                  interquartileRange: interquartileRange)
    }
    public func transform(_ values: [Double]) -> [Double] { values.map(transform) }
    public func inverseTransform(_ number: Double) -> Double {
        number * interquartileRange + median
    }
    public func inverseTransform(_ values: [Double]) -> [Double] { values.map(inverseTransform) }
}

/// Fitted max-abs scaler; see ``MinMaxScaler``. A zero training
/// vector fits with scale 1, so transforms stay zero.
public struct MaxAbsScaler: Sendable, Equatable, Codable {
    public let scale: Double

    public init?(fitting values: [Double]) {
        guard !values.isEmpty, values.allSatisfy(\.isFinite),
              let largest = values.map({ abs($0) }).max()
        else { return nil }
        scale = largest > 0 ? largest : 1
    }

    public func transform(_ number: Double) -> Double { number / scale }
    public func transform(_ values: [Double]) -> [Double] { values.map(transform) }
    public func inverseTransform(_ number: Double) -> Double { number * scale }
    public func inverseTransform(_ values: [Double]) -> [Double] { values.map(inverseTransform) }
}

// MARK: - Streaming statistics

/// Online mean/variance/min/max by Welford's algorithm: constant
/// memory, one pass, and two partial results can be merged
/// (parallel/streaming shards). Non-finite updates are ignored and
/// counted in ``ignoredCount``.
public struct OnlineStatistics: Sendable, Equatable {
    public private(set) var count = 0
    public private(set) var ignoredCount = 0
    public private(set) var mean = 0.0
    public private(set) var minimum = Double.infinity
    public private(set) var maximum = -Double.infinity
    private var sumOfSquaredDifferences = 0.0

    public init() {}

    public mutating func update(_ value: Double) {
        guard value.isFinite else { ignoredCount += 1; return }
        count += 1
        minimum = min(minimum, value)
        maximum = max(maximum, value)
        let delta = value - mean
        mean += delta / Double(count)
        sumOfSquaredDifferences += delta * (value - mean)
    }

    public mutating func update<S: Sequence>(_ values: S) where S.Element == Double {
        for value in values { update(value) }
    }

    /// Chan et al. parallel combination of two partial statistics.
    public func merged(with other: OnlineStatistics) -> OnlineStatistics {
        var result = OnlineStatistics()
        result.ignoredCount = ignoredCount + other.ignoredCount
        guard count > 0 else { result = other; result.ignoredCount = ignoredCount + other.ignoredCount; return result }
        guard other.count > 0 else { var copy = self; copy.ignoredCount += other.ignoredCount; return copy }
        result.count = count + other.count
        result.minimum = min(minimum, other.minimum)
        result.maximum = max(maximum, other.maximum)
        let delta = other.mean - mean
        result.mean = mean + delta * Double(other.count) / Double(result.count)
        result.sumOfSquaredDifferences = sumOfSquaredDifferences
            + other.sumOfSquaredDifferences
            + delta * delta * Double(count) * Double(other.count) / Double(result.count)
        return result
    }

    public var variance: Double {
        count > 0 ? sumOfSquaredDifferences / Double(count) : .nan
    }
    public var sampleVariance: Double {
        count > 1 ? sumOfSquaredDifferences / Double(count - 1) : .nan
    }
    public var standardDeviation: Double { variance.squareRoot() }

    /// Z-score of `value` against the statistics seen so far.
    public func zScore(_ value: Double) -> Double {
        Normalisation.zScore(number: value, mean: mean, standardDeviation: standardDeviation)
    }

    /// Min-max position of `value` within the range seen so far.
    public func minMaxNormalised(_ value: Double) -> Double {
        Normalisation.scaleFrom0To1(number: value, from: minimum, to: maximum)
    }
}

/// Exponential moving average with smoothing factor `alpha` in
/// `(0, 1]` (higher reacts faster). The first finite value seeds it;
/// non-finite updates are ignored.
public struct ExponentialMovingAverage: Sendable, Equatable {
    public let alpha: Double
    public private(set) var value: Double?
    public private(set) var count = 0

    public init?(alpha: Double) {
        guard alpha > 0, alpha <= 1 else { return nil }
        self.alpha = alpha
    }

    @discardableResult
    public mutating func update(_ newValue: Double) -> Double? {
        guard newValue.isFinite else { return value }
        count += 1
        value = value.map { $0 + alpha * (newValue - $0) } ?? newValue
        return value
    }
}

/// Streaming quantile estimate by the P² algorithm (Jain & Chlamtac):
/// five markers, constant memory, no stored samples. Exact for the
/// first five values' ordering, then an estimate that converges as
/// the stream grows. Non-finite updates are ignored.
public struct StreamingQuantile: Sendable {
    public let probability: Double
    public private(set) var count = 0
    private var initial: [Double] = []
    private var heights: [Double] = []      // marker heights q0...q4
    private var positions: [Double] = []    // marker positions n0...n4
    private var desired: [Double] = []      // desired positions
    private var increments: [Double] = []

    public init?(probability: Double) {
        guard probability > 0, probability < 1 else { return nil }
        self.probability = probability
    }

    public mutating func update(_ value: Double) {
        guard value.isFinite else { return }
        count += 1
        if heights.isEmpty {
            initial.append(value)
            if initial.count == 5 {
                heights = initial.sorted()
                initial = []
                positions = [1, 2, 3, 4, 5]
                let p = probability
                desired = [1, 1 + 2 * p, 1 + 4 * p, 3 + 2 * p, 5]
                increments = [0, p / 2, p, (1 + p) / 2, 1]
            }
            return
        }
        let cell: Int
        if value < heights[0] {
            heights[0] = value
            cell = 0
        } else if value < heights[1] {
            cell = 0
        } else if value < heights[2] {
            cell = 1
        } else if value < heights[3] {
            cell = 2
        } else if value <= heights[4] {
            cell = 3
        } else {
            heights[4] = value
            cell = 3
        }
        for index in (cell + 1)..<5 { positions[index] += 1 }
        for index in 0..<5 { desired[index] += increments[index] }
        for index in 1..<4 {
            let difference = desired[index] - positions[index]
            if (difference >= 1 && positions[index + 1] - positions[index] > 1)
                || (difference <= -1 && positions[index - 1] - positions[index] < -1) {
                let sign = difference > 0 ? 1.0 : -1.0
                let candidate = parabolic(index: index, sign: sign)
                heights[index] = (candidate > heights[index - 1]
                    && candidate < heights[index + 1])
                    ? candidate
                    : linear(index: index, sign: sign)
                positions[index] += sign
            }
        }
    }

    private func parabolic(index: Int, sign: Double) -> Double {
        let (q, n) = (heights, positions)
        return q[index] + sign / (n[index + 1] - n[index - 1]) * (
            (n[index] - n[index - 1] + sign) * (q[index + 1] - q[index])
                / (n[index + 1] - n[index])
            + (n[index + 1] - n[index] - sign) * (q[index] - q[index - 1])
                / (n[index] - n[index - 1]))
    }

    private func linear(index: Int, sign: Double) -> Double {
        let neighbour = index + Int(sign)
        return heights[index] + sign * (heights[neighbour] - heights[index])
            / (positions[neighbour] - positions[index])
    }

    /// Current estimate; `NaN` before any finite value. With fewer
    /// than five values it is the exact quantile of those seen.
    public var estimate: Double {
        if !heights.isEmpty { return heights[2] }
        return Normalisation.quantile(initial, probability: probability)
    }
}
