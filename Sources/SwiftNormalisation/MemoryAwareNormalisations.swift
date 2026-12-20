import Foundation
#if canImport(Dispatch)
import Dispatch
#endif

/// Memory-aware variants: the caller chooses the memory/processing
/// trade-off instead of the library choosing for them.
///
/// - **Allocating** (the original collection methods): a fresh output
///   array, 8 extra bytes per element for `Double` (4 for `Float`),
///   input untouched.
/// - **In-place** (`…InPlace` with an ``Normalisation/Execution``):
///   zero extra allocation, the caller's buffer is overwritten.
///   Statistics are computed in chunked passes first, then the
///   transform runs over the same buffer, serially or in parallel.
///   The one exception is robust normalisation, which needs a sorted
///   copy as scratch (8 bytes per element, released on return).
/// - **Streaming/chunked** (``Normalisation/MemoryStrategy/streaming(chunkSize:)``,
///   ``StreamingNormaliser``, ``ChunkedTransformer``): working memory
///   is one chunk (or O(1) statistics), independent of the data size.
/// - **Fused** (`fused…`): normalisation and the following elementwise
///   function in one transform pass, no intermediate array.
/// - **Native `Float`** (`…FloatNative` / `…FloatInPlace`): computed
///   in `Float` throughout, half the bytes of `Double`. The older
///   `…Float` methods compute in `Double` and round back.
/// - **SIMD**: wider lanes (`SIMD8<Float>`, `SIMD4<Double>`) for the
///   linear/sigmoid kernels.
///
/// Contracts match the allocating methods: empty gives empty (or stays
/// empty in place), a constant collection or any non-finite element
/// gives all `NaN` where the allocating method does, and the zero
/// vector stays zero for L1/L2. Parallel chunked reductions can differ
/// from the serial result in the last bits; elementwise and exact-bound
/// transforms are exact.
extension Normalisation {

    /// How much extra memory a collection method may use beyond its
    /// input (and, for the returning variants, its output).
    public enum MemoryStrategy: Sendable, Equatable {
        /// One fresh output array; no other per-element storage.
        case allocating
        /// Process in chunks of at most `chunkSize` elements, so the
        /// working set beyond input/output is one chunk. `chunkSize`
        /// must be positive; otherwise the result is all `NaN`.
        /// For data that does not fit in memory at all, fit a
        /// ``StreamingNormaliser`` chunk by chunk instead and transform
        /// each chunk as it arrives.
        case streaming(chunkSize: Int)
    }

    // MARK: - True in-place variants (zero extra allocation)

    /// In-place min-max normalisation: no output allocation, the
    /// buffer is overwritten. `execution` chooses serial or parallel
    /// chunked statistics + transform; below the parallel threshold
    /// the serial path runs. Constant/non-finite input becomes all
    /// `NaN`, exactly as ``minMaxNormalised(_:)``.
    public static func minMaxNormaliseInPlace(
        _ values: inout [Double], execution: Execution
    ) {
        guard !values.isEmpty else { return }
        guard let bounds = boundsStats(values, execution: execution),
              bounds.upper > bounds.lower
        else { fillNaNInPlace(&values, execution: execution); return }
        linearTransformInPlace(&values, offset: bounds.lower,
                               factor: 1 / (bounds.upper - bounds.lower),
                               execution: execution)
    }

    /// In-place z-score normalisation; see
    /// ``minMaxNormaliseInPlace(_:execution:)``. The mean/variance
    /// passes run over the original buffer before anything is
    /// overwritten, with a Welford fallback at extreme magnitudes,
    /// as in ``zScoreNormalised(_:)``.
    public static func zScoreNormaliseInPlace(
        _ values: inout [Double], execution: Execution
    ) {
        guard !values.isEmpty else { return }
        guard let stats = meanAndStandardDeviationStats(values, execution: execution)
        else { fillNaNInPlace(&values, execution: execution); return }
        linearTransformInPlace(&values, offset: stats.mean,
                               factor: 1 / stats.standardDeviation,
                               execution: execution)
    }

    /// In-place robust (median/IQR) normalisation. This is the one
    /// in-place variant that is not zero-extra: quantiles need a
    /// sorted scratch copy (8 bytes per element, released on return).
    /// The transform itself overwrites the caller's buffer.
    public static func robustNormaliseInPlace(
        _ values: inout [Double], execution: Execution
    ) {
        guard !values.isEmpty else { return }
        guard values.allSatisfy(\.isFinite) else {
            fillNaNInPlace(&values, execution: execution); return
        }
        let sorted = values.sorted()
        let median = quantile(sorted: sorted, probability: 0.5)
        let iqr = quantile(sorted: sorted, probability: 0.75)
            - quantile(sorted: sorted, probability: 0.25)
        guard iqr > 0 else { fillNaNInPlace(&values, execution: execution); return }
        linearTransformInPlace(&values, offset: median, factor: 1 / iqr,
                               execution: execution)
    }

    /// In-place L1 normalisation; the zero vector stays zero.
    public static func l1NormaliseInPlace(
        _ values: inout [Double], execution: Execution
    ) {
        guard !values.isEmpty else { return }
        guard let scale = maxAbsStats(values, execution: execution) else {
            fillNaNInPlace(&values, execution: execution); return
        }
        guard scale > 0 else { return }
        let scaledSum = partialSums(values, execution: execution) { abs($0 / scale) }
        linearTransformInPlace(&values, offset: 0,
                               factor: (1 / scale) / scaledSum,
                               execution: execution)
    }

    /// In-place L2 normalisation; the zero vector stays zero.
    public static func l2NormaliseInPlace(
        _ values: inout [Double], execution: Execution
    ) {
        guard !values.isEmpty else { return }
        guard let scale = maxAbsStats(values, execution: execution) else {
            fillNaNInPlace(&values, execution: execution); return
        }
        guard scale > 0 else { return }
        let scaledNorm = partialSums(values, execution: execution) {
            let x = $0 / scale; return x * x
        }.squareRoot()
        linearTransformInPlace(&values, offset: 0,
                               factor: (1 / scale) / scaledNorm,
                               execution: execution)
    }

    /// In-place softmax: exponentiate in the caller's buffer, then
    /// divide by the chunked sum. A constant collection becomes
    /// uniform, as in ``softmax(_:)``.
    public static func softmaxInPlace(
        _ values: inout [Double], execution: Execution
    ) {
        guard !values.isEmpty else { return }
        guard let bounds = boundsStats(values, execution: execution) else {
            fillNaNInPlace(&values, execution: execution); return
        }
        let maximum = bounds.upper
        transformInPlace(&values, execution: execution) { exp($0 - maximum) }
        let sum = partialSums(values, execution: execution) { $0 }
        linearTransformInPlace(&values, offset: 0, factor: 1 / sum,
                               execution: execution)
    }

    /// In-place sigmoid over the caller's buffer.
    public static func sigmoidInPlace(
        _ values: inout [Double], execution: Execution
    ) {
        transformInPlace(&values, execution: execution) { sigmoid(number: $0) }
    }

    // MARK: - Memory strategy + execution

    /// Min-max normalisation with an explicit ``MemoryStrategy`` and
    /// ``Execution``. `.allocating` is the original method;
    /// `.streaming(chunkSize:)` computes the bounds and writes the
    /// output chunk by chunk (the output array itself still exists —
    /// use ``StreamingNormaliser`` when even that is too much).
    /// With `.parallel`, chunks are grouped into a bounded number of
    /// work ranges aligned to chunk boundaries.
    public static func minMaxNormalised(
        _ values: [Double], memory: MemoryStrategy, execution: Execution = .serial
    ) -> [Double] {
        switch memory {
        case .allocating:
            return minMaxNormalised(values, execution: execution)
        case .streaming(let chunkSize):
            guard !values.isEmpty else { return [] }
            guard chunkSize > 0,
                  let bounds = boundsStats(values, execution: execution,
                                           alignment: chunkSize),
                  bounds.upper > bounds.lower
            else { return nanArrayMemory(values.count) }
            return chunkedLinearOutput(
                values, chunkSize: chunkSize, execution: execution,
                offset: bounds.lower, factor: 1 / (bounds.upper - bounds.lower))
        }
    }

    /// Z-score normalisation with an explicit ``MemoryStrategy`` and
    /// ``Execution``; see ``minMaxNormalised(_:memory:execution:)``.
    public static func zScoreNormalised(
        _ values: [Double], memory: MemoryStrategy, execution: Execution = .serial
    ) -> [Double] {
        switch memory {
        case .allocating:
            return zScoreNormalised(values, execution: execution)
        case .streaming(let chunkSize):
            guard !values.isEmpty else { return [] }
            guard chunkSize > 0,
                  let stats = meanAndStandardDeviationStats(
                    values, execution: execution, alignment: chunkSize)
            else { return nanArrayMemory(values.count) }
            return chunkedLinearOutput(
                values, chunkSize: chunkSize, execution: execution,
                offset: stats.mean, factor: 1 / stats.standardDeviation)
        }
    }

    // MARK: - Chunked processing

    /// Calls `body` once per chunk of at most `chunkSize` elements,
    /// in order, without copying. A non-positive `chunkSize` calls
    /// `body` zero times.
    public static func forEachChunk(
        _ values: [Double], chunkSize: Int,
        _ body: (ArraySlice<Double>) -> Void
    ) {
        guard chunkSize > 0 else { return }
        var start = 0
        while start < values.count {
            let end = min(start + chunkSize, values.count)
            body(values[start..<end])
            start = end
        }
    }

    /// Transforms the buffer chunk by chunk in place. `body` receives
    /// each chunk as an `inout` slice and must not change its count
    /// (extra elements are ignored, missing ones keep their values).
    /// Mutating the slice may copy that one chunk — working memory
    /// stays proportional to `chunkSize`, never to the whole buffer.
    /// A non-positive `chunkSize` is a no-op.
    public static func transformChunksInPlace(
        _ values: inout [Double], chunkSize: Int,
        _ body: (inout ArraySlice<Double>) -> Void
    ) {
        guard chunkSize > 0 else { return }
        var start = 0
        while start < values.count {
            let end = min(start + chunkSize, values.count)
            var chunk = values[start..<end]
            body(&chunk)
            for (offset, index) in (start..<end).enumerated()
            where offset < chunk.count {
                values[index] = chunk[chunk.startIndex + offset]
            }
            start = end
        }
    }

    // MARK: - Fused variants (one transform pass, no intermediate)

    /// Generic fused min-max: normalise and apply `transform` in the
    /// same pass over the caller's buffer — no intermediate array,
    /// unlike `minMaxNormalised(values).map(transform)`.
    public static func fusedMinMaxNormaliseInPlace(
        _ values: inout [Double], execution: Execution = .serial,
        then transform: @escaping (Double) -> Double
    ) {
        guard !values.isEmpty else { return }
        guard let bounds = boundsStats(values, execution: execution),
              bounds.upper > bounds.lower
        else { fillNaNInPlace(&values, execution: execution); return }
        let lower = bounds.lower
        let factor = 1 / (bounds.upper - bounds.lower)
        transformInPlace(&values, execution: execution) {
            transform(($0 - lower) * factor)
        }
    }

    /// Generic fused z-score; see
    /// ``fusedMinMaxNormaliseInPlace(_:execution:then:)``.
    public static func fusedZScoreNormaliseInPlace(
        _ values: inout [Double], execution: Execution = .serial,
        then transform: @escaping (Double) -> Double
    ) {
        guard !values.isEmpty else { return }
        guard let stats = meanAndStandardDeviationStats(values, execution: execution)
        else { fillNaNInPlace(&values, execution: execution); return }
        let mean = stats.mean
        let factor = 1 / stats.standardDeviation
        transformInPlace(&values, execution: execution) {
            transform(($0 - mean) * factor)
        }
    }

    /// Allocating generic fused min-max: one output array, one
    /// transform pass, no intermediate.
    public static func fusedMinMaxNormalised(
        _ values: [Double], execution: Execution = .serial,
        then transform: @escaping (Double) -> Double
    ) -> [Double] {
        var output = values
        fusedMinMaxNormaliseInPlace(&output, execution: execution, then: transform)
        return output
    }

    /// Allocating generic fused z-score; see
    /// ``fusedMinMaxNormalised(_:execution:then:)``.
    public static func fusedZScoreNormalised(
        _ values: [Double], execution: Execution = .serial,
        then transform: @escaping (Double) -> Double
    ) -> [Double] {
        var output = values
        fusedZScoreNormaliseInPlace(&output, execution: execution, then: transform)
        return output
    }

    /// `sigmoid(minMaxNormalised(values))` in one transform pass.
    public static func fusedMinMaxSigmoid(
        _ values: [Double], execution: Execution = .serial
    ) -> [Double] {
        fusedMinMaxNormalised(values, execution: execution) { sigmoid(number: $0) }
    }

    /// In-place ``fusedMinMaxSigmoid(_:execution:)``: zero extra.
    public static func fusedMinMaxSigmoidInPlace(
        _ values: inout [Double], execution: Execution = .serial
    ) {
        fusedMinMaxNormaliseInPlace(&values, execution: execution) {
            sigmoid(number: $0)
        }
    }

    /// `sigmoid(zScoreNormalised(values))` in one transform pass —
    /// the usual "standardise, then squash to (0, 1)".
    public static func fusedZScoreSigmoid(
        _ values: [Double], execution: Execution = .serial
    ) -> [Double] {
        fusedZScoreNormalised(values, execution: execution) { sigmoid(number: $0) }
    }

    /// In-place ``fusedZScoreSigmoid(_:execution:)``: zero extra.
    public static func fusedZScoreSigmoidInPlace(
        _ values: inout [Double], execution: Execution = .serial
    ) {
        fusedZScoreNormaliseInPlace(&values, execution: execution) {
            sigmoid(number: $0)
        }
    }

    /// `tanh(zScoreNormalised(values))` in one transform pass.
    public static func fusedZScoreTanh(
        _ values: [Double], execution: Execution = .serial
    ) -> [Double] {
        fusedZScoreNormalised(values, execution: execution) { tanh(number: $0) }
    }

    /// In-place ``fusedZScoreTanh(_:execution:)``: zero extra.
    public static func fusedZScoreTanhInPlace(
        _ values: inout [Double], execution: Execution = .serial
    ) {
        fusedZScoreNormaliseInPlace(&values, execution: execution) {
            tanh(number: $0)
        }
    }

    /// Z-scores clamped to `[-limit, limit]` in one transform pass,
    /// as ``clippedZScoreNormalised(_:limit:)`` but fused (and with
    /// an in-place form). `limit` must be positive and finite,
    /// otherwise every element is `NaN`.
    public static func fusedZScoreClamped(
        _ values: [Double], limit: Double = 3, execution: Execution = .serial
    ) -> [Double] {
        var output = values
        fusedZScoreClampedInPlace(&output, limit: limit, execution: execution)
        return output
    }

    /// In-place ``fusedZScoreClamped(_:limit:execution:)``: zero extra.
    public static func fusedZScoreClampedInPlace(
        _ values: inout [Double], limit: Double = 3,
        execution: Execution = .serial
    ) {
        guard !values.isEmpty else { return }
        guard limit > 0, limit.isFinite else {
            fillNaNInPlace(&values, execution: execution); return
        }
        fusedZScoreNormaliseInPlace(&values, execution: execution) {
            min(max($0, -limit), limit)
        }
    }

    // MARK: - Native Float (computed in Float, half the bytes)

    /// Native `Float` sigmoid, computed with `expf` in `Float`
    /// throughout. Saturates at infinities, `NaN` stays `NaN`.
    public static func sigmoidFloatNative(number: Float) -> Float {
        if number >= 0 {
            return 1 / (1 + expf(-number))
        } else {
            let e = expf(number)
            return e / (1 + e)
        }
    }

    /// Native `Float` sigmoid over a collection (allocating).
    public static func sigmoidFloatNative(
        _ values: [Float], execution: Execution = .serial
    ) -> [Float] {
        var output = values
        sigmoidFloatInPlace(&output, execution: execution)
        return output
    }

    /// In-place native `Float` sigmoid: zero extra, 4 bytes/element.
    public static func sigmoidFloatInPlace(
        _ values: inout [Float], execution: Execution = .serial
    ) {
        transformInPlace(&values, execution: execution) {
            sigmoidFloatNative(number: $0)
        }
    }

    /// Native `Float` min-max normalisation (allocating), computed
    /// in `Float` with max-abs prescaling so extreme ranges do not
    /// overflow. Constant/non-finite input gives all `NaN`.
    public static func minMaxNormalisedFloatNative(
        _ values: [Float], execution: Execution = .serial
    ) -> [Float] {
        var output = values
        minMaxNormaliseFloatInPlace(&output, execution: execution)
        return output
    }

    /// In-place native `Float` min-max; see
    /// ``minMaxNormalisedFloatNative(_:execution:)``.
    public static func minMaxNormaliseFloatInPlace(
        _ values: inout [Float], execution: Execution = .serial
    ) {
        guard !values.isEmpty else { return }
        guard let bounds = boundsStats(values, execution: execution),
              bounds.upper > bounds.lower
        else { fillNaNInPlace(&values, execution: execution); return }
        let scale = max(abs(bounds.lower), abs(bounds.upper))
        let lowerScaled = bounds.lower / scale
        let rangeScaled = bounds.upper / scale - lowerScaled
        let factor = (1 / scale) / rangeScaled
        let shift = lowerScaled / rangeScaled
        transformInPlace(&values, execution: execution) { $0 * factor - shift }
    }

    /// Native `Float` z-score normalisation (allocating), computed
    /// in `Float` with max-abs prescaling. Constant/non-finite input
    /// gives all `NaN`.
    public static func zScoreNormalisedFloatNative(
        _ values: [Float], execution: Execution = .serial
    ) -> [Float] {
        var output = values
        zScoreNormaliseFloatInPlace(&output, execution: execution)
        return output
    }

    /// In-place native `Float` z-score; see
    /// ``zScoreNormalisedFloatNative(_:execution:)``.
    public static func zScoreNormaliseFloatInPlace(
        _ values: inout [Float], execution: Execution = .serial
    ) {
        guard !values.isEmpty else { return }
        guard let scale = maxAbsStats(values, execution: execution), scale > 0
        else { fillNaNInPlace(&values, execution: execution); return }
        let meanScaled = partialSums(values, execution: execution) { $0 / scale }
            / Float(values.count)
        let varianceScaled = partialSums(values, execution: execution) {
            let difference = $0 / scale - meanScaled
            return difference * difference
        } / Float(values.count)
        let deviationScaled = varianceScaled.squareRoot()
        guard deviationScaled > 0, deviationScaled.isFinite else {
            fillNaNInPlace(&values, execution: execution); return
        }
        let factor = (1 / scale) / deviationScaled
        let shift = meanScaled / deviationScaled
        transformInPlace(&values, execution: execution) { $0 * factor - shift }
    }

    /// Native `Float` softmax (allocating), computed with `expf`.
    /// A constant collection becomes uniform; non-finite input gives
    /// all `NaN`.
    public static func softmaxFloatNative(
        _ values: [Float], execution: Execution = .serial
    ) -> [Float] {
        var output = values
        softmaxFloatInPlace(&output, execution: execution)
        return output
    }

    /// In-place native `Float` softmax; see
    /// ``softmaxFloatNative(_:execution:)``.
    public static func softmaxFloatInPlace(
        _ values: inout [Float], execution: Execution = .serial
    ) {
        guard !values.isEmpty else { return }
        guard let bounds = boundsStats(values, execution: execution) else {
            fillNaNInPlace(&values, execution: execution); return
        }
        let maximum = bounds.upper
        transformInPlace(&values, execution: execution) { expf($0 - maximum) }
        let sum = partialSums(values, execution: execution) { $0 }
        let factor = 1 / sum
        transformInPlace(&values, execution: execution) { $0 * factor }
    }

    // MARK: - SIMD

    /// SIMD linear scaling of eight `Float` lanes at once, same
    /// degenerate-range contract as the scalar ``scale``.
    public static func scale(
        _ numbers: SIMD8<Float>, minMeasure: Float, maxMeasure: Float,
        minScale: Float, maxScale: Float
    ) -> SIMD8<Float> {
        if minScale == maxScale { return SIMD8(repeating: minScale) }
        if minMeasure == maxMeasure { return SIMD8(repeating: .nan) }
        let factor = (maxScale - minScale) / (maxMeasure - minMeasure)
        return (numbers - minMeasure) * factor + minScale
    }

    /// SIMD sigmoid of eight `Float` lanes; each lane matches
    /// ``sigmoidFloatNative(number:)``.
    public static func sigmoid(_ numbers: SIMD8<Float>) -> SIMD8<Float> {
        var result = SIMD8<Float>()
        for lane in 0..<8 {
            result[lane] = sigmoidFloatNative(number: numbers[lane])
        }
        return result
    }

    /// SIMD sigmoid of four `Float` lanes; each lane matches
    /// ``sigmoidFloatNative(number:)``.
    public static func sigmoid(_ numbers: SIMD4<Float>) -> SIMD4<Float> {
        SIMD4(sigmoidFloatNative(number: numbers.x),
              sigmoidFloatNative(number: numbers.y),
              sigmoidFloatNative(number: numbers.z),
              sigmoidFloatNative(number: numbers.w))
    }

    /// In-place linear transform `(x - offset) * factor` processed
    /// four `Double` lanes at a time (scalar tail), zero extra
    /// allocation. Non-finite `offset`/`factor` gives all `NaN`.
    public static func linearTransformSIMDInPlace(
        _ values: inout [Double], offset: Double, factor: Double,
        execution: Execution = .serial
    ) {
        guard !values.isEmpty else { return }
        guard offset.isFinite, factor.isFinite else {
            fillNaNInPlace(&values, execution: execution); return
        }
        let ranges = memoryRanges(count: values.count, execution: execution)
        values.withUnsafeMutableBufferPointer { buffer in
            guard let base = buffer.baseAddress else { return }
            runRanges(ranges) { range in
                var index = range.lowerBound
                while index + 4 <= range.upperBound {
                    var lanes = SIMD4<Double>(base[index], base[index + 1],
                                              base[index + 2], base[index + 3])
                    lanes = (lanes - offset) * factor
                    base[index] = lanes.x
                    base[index + 1] = lanes.y
                    base[index + 2] = lanes.z
                    base[index + 3] = lanes.w
                    index += 4
                }
                while index < range.upperBound {
                    base[index] = (base[index] - offset) * factor
                    index += 1
                }
            }
        }
    }

    /// In-place linear transform `(x - offset) * factor` processed
    /// eight `Float` lanes at a time (scalar tail), zero extra
    /// allocation. Non-finite `offset`/`factor` gives all `NaN`.
    public static func linearTransformSIMDInPlace(
        _ values: inout [Float], offset: Float, factor: Float,
        execution: Execution = .serial
    ) {
        guard !values.isEmpty else { return }
        guard offset.isFinite, factor.isFinite else {
            fillNaNInPlace(&values, execution: execution); return
        }
        let ranges = memoryRanges(count: values.count, execution: execution)
        values.withUnsafeMutableBufferPointer { buffer in
            guard let base = buffer.baseAddress else { return }
            runRanges(ranges) { range in
                var index = range.lowerBound
                while index + 8 <= range.upperBound {
                    var lanes = SIMD8<Float>()
                    for lane in 0..<8 { lanes[lane] = base[index + lane] }
                    lanes = (lanes - offset) * factor
                    for lane in 0..<8 { base[index + lane] = lanes[lane] }
                    index += 8
                }
                while index < range.upperBound {
                    base[index] = (base[index] - offset) * factor
                    index += 1
                }
            }
        }
    }

    // MARK: - Internals

    fileprivate static func nanArrayMemory(_ count: Int) -> [Double] {
        [Double](repeating: .nan, count: count)
    }

    /// Work ranges for an execution: one serial range, or a bounded
    /// number of parallel ranges (several per worker), optionally
    /// aligned to chunk boundaries. Below the threshold, serial.
    fileprivate static func memoryRanges(
        count: Int, execution: Execution, alignment: Int = 1
    ) -> [Range<Int>] {
        guard count > 0 else { return [] }
        switch execution {
        case .serial:
            return [0..<count]
        case .parallel(let workers, let threshold):
            guard count >= max(threshold, 1), count > 1 else { return [0..<count] }
            let degree = workers > 0
                ? workers : ProcessInfo.processInfo.activeProcessorCount
            var rangeCount = min(max(degree, 1) * 4, count)
            if alignment > 1 {
                rangeCount = min(rangeCount, (count + alignment - 1) / alignment)
            }
            guard rangeCount > 1 else { return [0..<count] }
            var rangeSize = (count + rangeCount - 1) / rangeCount
            if alignment > 1 {
                rangeSize = ((rangeSize + alignment - 1) / alignment) * alignment
            }
            return stride(from: 0, to: count, by: rangeSize).map {
                $0..<min($0 + rangeSize, count)
            }
        }
    }

    fileprivate static func runRanges(
        _ ranges: [Range<Int>], _ body: @escaping (Range<Int>) -> Void
    ) {
        if ranges.count <= 1 {
            if let range = ranges.first { body(range) }
        } else {
            DispatchQueue.concurrentPerform(iterations: ranges.count) {
                body(ranges[$0])
            }
        }
    }

    fileprivate static func transformInPlace<Element>(
        _ values: inout [Element], execution: Execution,
        _ transform: @escaping (Element) -> Element
    ) {
        guard !values.isEmpty else { return }
        let ranges = memoryRanges(count: values.count, execution: execution)
        values.withUnsafeMutableBufferPointer { buffer in
            guard let base = buffer.baseAddress else { return }
            runRanges(ranges) { range in
                for index in range {
                    base[index] = transform(base[index])
                }
            }
        }
    }

    fileprivate static func linearTransformInPlace(
        _ values: inout [Double], offset: Double, factor: Double,
        execution: Execution
    ) {
        guard !values.isEmpty else { return }
        let ranges = memoryRanges(count: values.count, execution: execution)
        values.withUnsafeMutableBufferPointer { buffer in
            guard let base = buffer.baseAddress else { return }
            runRanges(ranges) { range in
                for index in range {
                    base[index] = (base[index] - offset) * factor
                }
            }
        }
    }

    fileprivate static func fillNaNInPlace<Element: FloatingPoint>(
        _ values: inout [Element], execution: Execution
    ) {
        transformInPlace(&values, execution: execution) { _ in Element.nan }
    }

    /// Chunked reduction: one partial per work range, combined in
    /// range order. Parallel sums can differ in the last bits.
    fileprivate static func partialSums<Element: FloatingPoint>(
        _ values: [Element], execution: Execution, alignment: Int = 1,
        _ term: @escaping (Element) -> Element
    ) -> Element {
        let ranges = memoryRanges(count: values.count, execution: execution,
                                  alignment: alignment)
        var partials = [Element](repeating: 0, count: ranges.count)
        values.withUnsafeBufferPointer { source in
            partials.withUnsafeMutableBufferPointer { destination in
                guard let sourceBase = source.baseAddress,
                      let destinationBase = destination.baseAddress
                else { return }
                let chunkBody = { (chunk: Int) in
                    // Four accumulators: breaks the serial dependency
                    // chain so the loop can pipeline/vectorise.
                    var sum0: Element = 0, sum1: Element = 0
                    var sum2: Element = 0, sum3: Element = 0
                    let range = ranges[chunk]
                    var index = range.lowerBound
                    while index + 4 <= range.upperBound {
                        sum0 += term(sourceBase[index])
                        sum1 += term(sourceBase[index + 1])
                        sum2 += term(sourceBase[index + 2])
                        sum3 += term(sourceBase[index + 3])
                        index += 4
                    }
                    while index < range.upperBound {
                        sum0 += term(sourceBase[index])
                        index += 1
                    }
                    destinationBase[chunk] = (sum0 + sum1) + (sum2 + sum3)
                }
                if ranges.count <= 1 {
                    if !ranges.isEmpty { chunkBody(0) }
                } else {
                    DispatchQueue.concurrentPerform(iterations: ranges.count) {
                        chunkBody($0)
                    }
                }
            }
        }
        return partials.reduce(0, +)
    }


    /// Explicit-arithmetic form of ``partialSums`` for the z-score
    /// statistics: `centredAt == nil` sums the values, otherwise it
    /// sums squared differences from the centre. No per-element
    /// closure call, so the parallel path stays fast.
    fileprivate static func partialSumDouble(
        _ values: [Double], execution: Execution, alignment: Int = 1,
        centredAt centre: Double?
    ) -> Double {
        let ranges = memoryRanges(count: values.count, execution: execution,
                                  alignment: alignment)
        var partials = [Double](repeating: 0, count: ranges.count)
        values.withUnsafeBufferPointer { source in
            partials.withUnsafeMutableBufferPointer { destination in
                guard let sourceBase = source.baseAddress,
                      let destinationBase = destination.baseAddress
                else { return }
                let chunkBody = { (chunk: Int) in
                    var sum0 = 0.0, sum1 = 0.0, sum2 = 0.0, sum3 = 0.0
                    let range = ranges[chunk]
                    var index = range.lowerBound
                    if let centre {
                        while index + 4 <= range.upperBound {
                            let a = sourceBase[index] - centre
                            let b = sourceBase[index + 1] - centre
                            let c = sourceBase[index + 2] - centre
                            let d = sourceBase[index + 3] - centre
                            sum0 += a * a; sum1 += b * b
                            sum2 += c * c; sum3 += d * d
                            index += 4
                        }
                        while index < range.upperBound {
                            let difference = sourceBase[index] - centre
                            sum0 += difference * difference
                            index += 1
                        }
                    } else {
                        while index + 4 <= range.upperBound {
                            sum0 += sourceBase[index]
                            sum1 += sourceBase[index + 1]
                            sum2 += sourceBase[index + 2]
                            sum3 += sourceBase[index + 3]
                            index += 4
                        }
                        while index < range.upperBound {
                            sum0 += sourceBase[index]
                            index += 1
                        }
                    }
                    destinationBase[chunk] = (sum0 + sum1) + (sum2 + sum3)
                }
                if ranges.count <= 1 {
                    if !ranges.isEmpty { chunkBody(0) }
                } else {
                    DispatchQueue.concurrentPerform(iterations: ranges.count) {
                        chunkBody($0)
                    }
                }
            }
        }
        return partials.reduce(0, +)
    }

    /// Exact bounds, or `nil` for empty/non-finite input. A constant
    /// collection returns equal bounds; the caller decides.
    fileprivate static func boundsStats<Element: FloatingPoint>(
        _ values: [Element], execution: Execution, alignment: Int = 1
    ) -> (lower: Element, upper: Element)? {
        guard !values.isEmpty else { return nil }
        let ranges = memoryRanges(count: values.count, execution: execution,
                                  alignment: alignment)
        var lowers = [Element](repeating: .infinity, count: ranges.count)
        var uppers = [Element](repeating: -.infinity, count: ranges.count)
        var finite = [Bool](repeating: true, count: ranges.count)
        values.withUnsafeBufferPointer { source in
            lowers.withUnsafeMutableBufferPointer { lowerBuffer in
                uppers.withUnsafeMutableBufferPointer { upperBuffer in
                    finite.withUnsafeMutableBufferPointer { finiteBuffer in
                        guard let sourceBase = source.baseAddress,
                              let lowerBase = lowerBuffer.baseAddress,
                              let upperBase = upperBuffer.baseAddress,
                              let finiteBase = finiteBuffer.baseAddress
                        else { return }
                        runRanges(Array(ranges.indices.map { $0..<$0 + 1 })) { single in
                            let chunk = single.lowerBound
                            var lower = Element.infinity
                            var upper = -Element.infinity
                            var allFinite = true
                            for index in ranges[chunk] {
                                let value = sourceBase[index]
                                if value.isFinite {
                                    if value < lower { lower = value }
                                    if value > upper { upper = value }
                                } else {
                                    allFinite = false
                                }
                            }
                            lowerBase[chunk] = lower
                            upperBase[chunk] = upper
                            finiteBase[chunk] = allFinite
                        }
                    }
                }
            }
        }
        guard finite.allSatisfy({ $0 }) else { return nil }
        return (lowers.min() ?? .infinity, uppers.max() ?? -.infinity)
    }

    /// Largest absolute value, or `nil` for non-finite input.
    /// Empty gives 0 (the zero vector).
    fileprivate static func maxAbsStats<Element: FloatingPoint>(
        _ values: [Element], execution: Execution
    ) -> Element? {
        guard !values.isEmpty else { return 0 }
        let ranges = memoryRanges(count: values.count, execution: execution)
        var partials = [Element](repeating: 0, count: ranges.count)
        var finite = [Bool](repeating: true, count: ranges.count)
        values.withUnsafeBufferPointer { source in
            partials.withUnsafeMutableBufferPointer { destination in
                finite.withUnsafeMutableBufferPointer { finiteBuffer in
                    guard let sourceBase = source.baseAddress,
                          let destinationBase = destination.baseAddress,
                          let finiteBase = finiteBuffer.baseAddress
                    else { return }
                    runRanges(Array(ranges.indices.map { $0..<$0 + 1 })) { single in
                        let chunk = single.lowerBound
                        var largest: Element = 0
                        var allFinite = true
                        for index in ranges[chunk] {
                            let value = sourceBase[index]
                            if value.isFinite {
                                largest = max(largest, abs(value))
                            } else {
                                allFinite = false
                            }
                        }
                        destinationBase[chunk] = largest
                        finiteBase[chunk] = allFinite
                    }
                }
            }
        }
        guard finite.allSatisfy({ $0 }) else { return nil }
        return partials.max() ?? 0
    }

    /// Mean and population standard deviation over the (still
    /// original) buffer, or `nil` for empty/constant/non-finite
    /// input. Two centred chunked passes, Welford fallback when the
    /// sums overflow — same contract as ``zScoreNormalised(_:)``.
    fileprivate static func meanAndStandardDeviationStats(
        _ values: [Double], execution: Execution, alignment: Int = 1
    ) -> (mean: Double, standardDeviation: Double)? {
        guard !values.isEmpty else { return nil }
        let sum = partialSumDouble(values, execution: execution,
                                   alignment: alignment, centredAt: nil)
        let mean = sum / Double(values.count)
        guard mean.isFinite else {
            return welfordStats(values)
        }
        let squared = partialSumDouble(values, execution: execution,
                                       alignment: alignment, centredAt: mean)
        let variance = squared / Double(values.count)
        guard variance.isFinite else {
            return welfordStats(values)
        }
        let standardDeviation = variance.squareRoot()
        guard standardDeviation > 0 else { return nil }
        return (mean, standardDeviation)
    }

    fileprivate static func welfordStats(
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

    /// Writes `(x - offset) * factor` into a fresh output array chunk
    /// by chunk: serially one chunk at a time, in parallel over
    /// chunk-aligned work ranges.
    fileprivate static func chunkedLinearOutput(
        _ values: [Double], chunkSize: Int, execution: Execution,
        offset: Double, factor: Double
    ) -> [Double] {
        var output = [Double](unsafeUninitializedCapacity: values.count) {
            _, initialized in initialized = values.count
        }
        let ranges: [Range<Int>]
        switch execution {
        case .serial:
            ranges = stride(from: 0, to: values.count, by: chunkSize).map {
                $0..<min($0 + chunkSize, values.count)
            }
        case .parallel:
            ranges = memoryRanges(count: values.count, execution: execution,
                                  alignment: chunkSize)
        }
        values.withUnsafeBufferPointer { source in
            output.withUnsafeMutableBufferPointer { destination in
                guard let sourceBase = source.baseAddress,
                      let destinationBase = destination.baseAddress
                else { return }
                if case .serial = execution {
                    for range in ranges {
                        for index in range {
                            destinationBase[index] =
                                (sourceBase[index] - offset) * factor
                        }
                    }
                } else {
                    runRanges(ranges) { range in
                        for index in range {
                            destinationBase[index] =
                                (sourceBase[index] - offset) * factor
                        }
                    }
                }
            }
        }
        return output
    }
}

/// Convenience alias so call sites can write `MemoryStrategy` without
/// the `Normalisation.` prefix.
public typealias MemoryStrategy = Normalisation.MemoryStrategy

// MARK: - Streaming normaliser (fit chunks, transform chunks)

/// Constant-memory normaliser for data that arrives in chunks: fit
/// the statistics chunk by chunk (O(1) memory, Welford via
/// ``OnlineStatistics``), then transform later chunks against the
/// fitted statistics, allocating or in place. This is the variant to
/// use when the whole dataset does not fit in memory: neither fitting
/// nor transforming ever holds more than the chunk you hand it.
///
/// Fitting ignores non-finite values (counted in ``ignoredCount``),
/// like ``OnlineStatistics``. Transforming follows the collection
/// contract: empty stays empty, a degenerate fit (nothing fitted, a
/// constant stream for min-max, zero spread for z-score) or a
/// non-finite element in the chunk makes every element `NaN`.
public struct StreamingNormaliser: Sendable {
    private var statistics = OnlineStatistics()

    public init() {}

    /// Fits one chunk of the stream. Call as often as chunks arrive.
    public mutating func fit(_ chunk: [Double]) {
        statistics.update(chunk)
    }

    /// Fits one chunk given as a slice, without copying it first.
    public mutating func fit(chunk: ArraySlice<Double>) {
        statistics.update(chunk)
    }

    /// Fits a single value.
    public mutating func fit(_ value: Double) {
        statistics.update(value)
    }

    public var count: Int { statistics.count }
    public var ignoredCount: Int { statistics.ignoredCount }
    public var minimum: Double { statistics.minimum }
    public var maximum: Double { statistics.maximum }
    public var mean: Double { statistics.mean }
    public var standardDeviation: Double { statistics.standardDeviation }

    /// Min-max position of one value within the fitted range;
    /// `NaN` for a degenerate fit, following ``Normalisation/scaleFrom0To1(number:from:to:)``.
    public func transformMinMax(_ value: Double) -> Double {
        statistics.minMaxNormalised(value)
    }

    /// Z-score of one value against the fitted statistics.
    public func transformZScore(_ value: Double) -> Double {
        statistics.zScore(value)
    }

    /// Min-max transforms a chunk against the fitted range
    /// (allocating one output array for the chunk).
    public func transformMinMax(
        _ values: [Double], execution: Normalisation.Execution = .serial
    ) -> [Double] {
        var output = values
        transformMinMaxInPlace(&output, execution: execution)
        return output
    }

    /// In-place min-max transform of a chunk: zero extra allocation.
    public func transformMinMaxInPlace(
        _ values: inout [Double],
        execution: Normalisation.Execution = .serial
    ) {
        guard !values.isEmpty else { return }
        guard count > 0, maximum > minimum,
              Normalisation.boundsStats(values, execution: execution) != nil
        else {
            Normalisation.fillNaNInPlace(&values, execution: execution)
            return
        }
        Normalisation.linearTransformInPlace(
            &values, offset: minimum, factor: 1 / (maximum - minimum),
            execution: execution)
    }

    /// Z-score transforms a chunk against the fitted statistics
    /// (allocating one output array for the chunk).
    public func transformZScore(
        _ values: [Double], execution: Normalisation.Execution = .serial
    ) -> [Double] {
        var output = values
        transformZScoreInPlace(&output, execution: execution)
        return output
    }

    /// In-place z-score transform of a chunk: zero extra allocation.
    public func transformZScoreInPlace(
        _ values: inout [Double],
        execution: Normalisation.Execution = .serial
    ) {
        guard !values.isEmpty else { return }
        let deviation = standardDeviation
        guard count > 0, deviation > 0,
              Normalisation.boundsStats(values, execution: execution) != nil
        else {
            Normalisation.fillNaNInPlace(&values, execution: execution)
            return
        }
        Normalisation.linearTransformInPlace(
            &values, offset: mean, factor: 1 / deviation,
            execution: execution)
    }
}

// MARK: - Chunked transformer (reusable buffer)

/// Reuses one chunk-sized buffer across many chunks, so processing a
/// long stream allocates once instead of once per chunk. Working
/// memory is `chunkSize` doubles (8 bytes each), independent of how
/// much data flows through.
public struct ChunkedTransformer {
    public let chunkSize: Int
    private var buffer: [Double] = []

    /// `nil` for a non-positive `chunkSize`.
    public init?(chunkSize: Int) {
        guard chunkSize > 0 else { return nil }
        self.chunkSize = chunkSize
        buffer.reserveCapacity(chunkSize)
    }

    /// Capacity of the reusable buffer; stable once warmed up.
    public var bufferCapacity: Int { buffer.capacity }

    /// Copies `chunk` into the reusable buffer, transforms it there,
    /// and returns a slice of the buffer. The slice is valid until
    /// the next call — copy it (`Array(slice)`) to keep it. Chunks
    /// larger than `chunkSize` grow the buffer; hand it chunks of at
    /// most `chunkSize` to keep memory constant.
    public mutating func process(
        _ chunk: [Double], using body: (inout [Double]) -> Void
    ) -> ArraySlice<Double> {
        buffer.removeAll(keepingCapacity: true)
        buffer.append(contentsOf: chunk)
        body(&buffer)
        return buffer[...]
    }

    /// Slice form of ``process(_:using:)``: copies the slice into
    /// the reusable buffer without an intermediate array.
    public mutating func process(
        chunk: ArraySlice<Double>, using body: (inout [Double]) -> Void
    ) -> ArraySlice<Double> {
        buffer.removeAll(keepingCapacity: true)
        buffer.append(contentsOf: chunk)
        body(&buffer)
        return buffer[...]
    }

    /// Transforms a whole buffer chunk by chunk through the reusable
    /// buffer, writing each chunk back in place. `body` must not
    /// change the chunk's count.
    public mutating func processInPlace(
        _ values: inout [Double], using body: (inout [Double]) -> Void
    ) {
        var start = 0
        while start < values.count {
            let end = min(start + chunkSize, values.count)
            buffer.removeAll(keepingCapacity: true)
            buffer.append(contentsOf: values[start..<end])
            body(&buffer)
            for (offset, index) in (start..<end).enumerated()
            where offset < buffer.count {
                values[index] = buffer[offset]
            }
            start = end
        }
    }

    /// Transforms a collection chunk by chunk through the reusable
    /// buffer into a fresh output array (the only per-element
    /// allocation is the output itself).
    public mutating func processAll(
        _ values: [Double], using body: (inout [Double]) -> Void
    ) -> [Double] {
        var output = values
        processInPlace(&output, using: body)
        return output
    }
}
