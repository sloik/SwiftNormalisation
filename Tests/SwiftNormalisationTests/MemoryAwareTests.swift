import XCTest
@testable import SwiftNormalisation

final class MemoryAwareTests: XCTestCase {
    private func assertClose(_ a: [Double], _ b: [Double], accuracy: Double = 1e-12,
                             file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(a.count, b.count, file: file, line: line)
        for (x, y) in zip(a, b) {
            if y.isNaN { XCTAssertTrue(x.isNaN, file: file, line: line) }
            else { XCTAssertEqual(x, y, accuracy: accuracy, file: file, line: line) }
        }
    }

    private func assertCloseFloat(_ a: [Float], _ b: [Double], accuracy: Double = 1e-6,
                                  file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(a.count, b.count, file: file, line: line)
        for (x, y) in zip(a, b) {
            if y.isNaN { XCTAssertTrue(x.isNaN, file: file, line: line) }
            else {
                XCTAssertEqual(Double(x), y, accuracy: accuracy,
                               file: file, line: line)
            }
        }
    }

    private func sample(count: Int) -> [Double] {
        var seed: UInt64 = 88172645463325252
        return (0..<count).map { _ in
            seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17
            return Double(seed % 100000) / 100.0 - 500
        }
    }

    func testInPlaceMatchesAllocating() {
        let values = [10.0, 20, 30, 60, -5, 42]
        var minMax = values
        Normalisation.minMaxNormaliseInPlace(&minMax, execution: .serial)
        assertClose(minMax, Normalisation.minMaxNormalised(values))
        // The pre-existing no-execution forms delegate to the serial
        // true in-place versions.
        var legacy = values
        Normalisation.minMaxNormaliseInPlace(&legacy)
        assertClose(legacy, minMax)

        var zScore = values
        Normalisation.zScoreNormaliseInPlace(&zScore, execution: .serial)
        assertClose(zScore, Normalisation.zScoreNormalised(values))

        var robust = values
        Normalisation.robustNormaliseInPlace(&robust, execution: .serial)
        assertClose(robust, Normalisation.robustNormalised(values))

        var l1 = [3.0, -1, 2]
        Normalisation.l1NormaliseInPlace(&l1, execution: .serial)
        assertClose(l1, Normalisation.l1Normalised([3, -1, 2]))

        var l2 = [3.0, 4]
        Normalisation.l2NormaliseInPlace(&l2, execution: .serial)
        assertClose(l2, [0.6, 0.8])

        var softmax = [1.0, 2, 3]
        Normalisation.softmaxInPlace(&softmax, execution: .serial)
        assertClose(softmax, Normalisation.softmax([1, 2, 3]))

        var sigmoid = [-2.0, 0, 2]
        Normalisation.sigmoidInPlace(&sigmoid, execution: .serial)
        assertClose(sigmoid, [-2.0, 0, 2].map { Normalisation.sigmoid(number: $0) })
    }

    func testInPlaceContracts() {
        var constant = [5.0, 5, 5]
        Normalisation.minMaxNormaliseInPlace(&constant, execution: .serial)
        assertClose(constant, [.nan, .nan, .nan])
        var constantZ = [5.0, 5]
        Normalisation.zScoreNormaliseInPlace(&constantZ, execution: .serial)
        assertClose(constantZ, [.nan, .nan])
        var constantRobust = [5.0, 5, 5]
        Normalisation.robustNormaliseInPlace(&constantRobust, execution: .serial)
        assertClose(constantRobust, [.nan, .nan, .nan])

        var nonFinite = [1.0, .infinity, 3]
        Normalisation.minMaxNormaliseInPlace(&nonFinite, execution: .serial)
        assertClose(nonFinite, [.nan, .nan, .nan])
        var nanSoftmax = [1.0, .nan]
        Normalisation.softmaxInPlace(&nanSoftmax, execution: .serial)
        assertClose(nanSoftmax, [.nan, .nan])

        var zeroL1 = [0.0, 0]
        Normalisation.l1NormaliseInPlace(&zeroL1, execution: .serial)
        XCTAssertEqual(zeroL1, [0, 0])
        var zeroL2 = [0.0, 0, 0]
        Normalisation.l2NormaliseInPlace(&zeroL2, execution: .serial)
        XCTAssertEqual(zeroL2, [0, 0, 0])

        var uniform = [7.0, 7, 7]
        Normalisation.softmaxInPlace(&uniform, execution: .serial)
        assertClose(uniform, [1.0 / 3, 1.0 / 3, 1.0 / 3])

        var empty: [Double] = []
        Normalisation.minMaxNormaliseInPlace(&empty, execution: .serial)
        Normalisation.zScoreNormaliseInPlace(&empty, execution: .serial)
        Normalisation.softmaxInPlace(&empty, execution: .serial)
        XCTAssertTrue(empty.isEmpty)

        // Extreme magnitudes: Welford fallback, constant stays NaN.
        var extreme = [1e308, 1e308]
        Normalisation.zScoreNormaliseInPlace(&extreme, execution: .serial)
        assertClose(extreme, [.nan, .nan])
    }

    func testParallelInPlaceMatchesSerial() {
        let values = sample(count: 100_000)
        let parallel = Normalisation.Execution.parallel(workers: 4, threshold: 1)

        var minMax = values
        Normalisation.minMaxNormaliseInPlace(&minMax, execution: parallel)
        // Exact bounds: bit-for-bit the allocating result.
        XCTAssertEqual(minMax, Normalisation.minMaxNormalised(values))

        var zScore = values
        Normalisation.zScoreNormaliseInPlace(&zScore, execution: parallel)
        assertClose(zScore, Normalisation.zScoreNormalised(values), accuracy: 1e-9)

        var softmax = values
        Normalisation.softmaxInPlace(&softmax, execution: parallel)
        assertClose(softmax, Normalisation.softmax(values), accuracy: 1e-12)

        var sigmoid = values
        Normalisation.sigmoidInPlace(&sigmoid, execution: parallel)
        XCTAssertEqual(sigmoid, values.map { Normalisation.sigmoid(number: $0) })

        var l2 = values
        Normalisation.l2NormaliseInPlace(&l2, execution: parallel)
        assertClose(l2, Normalisation.l2Normalised(values), accuracy: 1e-12)
    }

    func testMemoryStrategyAndChunking() {
        let values = sample(count: 10_001)
        assertClose(
            Normalisation.minMaxNormalised(values, memory: .allocating),
            Normalisation.minMaxNormalised(values))
        assertClose(
            Normalisation.minMaxNormalised(values, memory: .streaming(chunkSize: 1024)),
            Normalisation.minMaxNormalised(values))
        assertClose(
            Normalisation.minMaxNormalised(
                values, memory: .streaming(chunkSize: 1024),
                execution: .parallel(workers: 4, threshold: 1)),
            Normalisation.minMaxNormalised(values))
        assertClose(
            Normalisation.zScoreNormalised(values, memory: .streaming(chunkSize: 777)),
            Normalisation.zScoreNormalised(values), accuracy: 1e-9)
        assertClose(
            Normalisation.zScoreNormalised(
                values, memory: .allocating,
                execution: .parallel(workers: 4, threshold: 1)),
            Normalisation.zScoreNormalised(values), accuracy: 1e-9)
        // Invalid chunk size and degenerate input follow the contract.
        assertClose(
            Normalisation.minMaxNormalised([1, 2], memory: .streaming(chunkSize: 0)),
            [.nan, .nan])
        XCTAssertEqual(
            Normalisation.minMaxNormalised([], memory: .streaming(chunkSize: 0)), [])
        assertClose(
            Normalisation.zScoreNormalised([5, 5], memory: .streaming(chunkSize: 1)),
            [.nan, .nan])

        var chunkSizes: [Int] = []
        Normalisation.forEachChunk(values, chunkSize: 4096) {
            chunkSizes.append($0.count)
        }
        XCTAssertEqual(chunkSizes, [4096, 4096, 1809])

        var chunked = [1.0, 2, 3, 4, 5]
        Normalisation.transformChunksInPlace(&chunked, chunkSize: 2) { chunk in
            for index in chunk.indices { chunk[index] *= 10 }
        }
        XCTAssertEqual(chunked, [10, 20, 30, 40, 50])
    }

    func testStreamingNormaliserAndChunkedTransformer() {
        let values = [10.0, 20, 30, 60, -5, 42, 17, 23]
        var normaliser = StreamingNormaliser()
        normaliser.fit(Array(values[0..<3]))
        normaliser.fit(Array(values[3..<6]))
        normaliser.fit(values[6])
        normaliser.fit([values[7], .nan])
        XCTAssertEqual(normaliser.count, values.count)
        XCTAssertEqual(normaliser.ignoredCount, 1)
        assertClose(normaliser.transformMinMax(values),
                    Normalisation.minMaxNormalised(values))
        assertClose(normaliser.transformZScore(values),
                    Normalisation.zScoreNormalised(values), accuracy: 1e-9)

        var inPlace = values
        normaliser.transformMinMaxInPlace(&inPlace)
        assertClose(inPlace, Normalisation.minMaxNormalised(values))
        var inPlaceZ = values
        normaliser.transformZScoreInPlace(
            &inPlaceZ, execution: .parallel(workers: 2, threshold: 1))
        assertClose(inPlaceZ, Normalisation.zScoreNormalised(values), accuracy: 1e-9)
        XCTAssertEqual(normaliser.transformMinMax(-5), 0)
        XCTAssertEqual(normaliser.transformMinMax(60), 1)

        // Degenerate / unfitted: all NaN, empty stays empty.
        let unfitted = StreamingNormaliser()
        assertClose(unfitted.transformMinMax([1, 2]), [.nan, .nan])
        XCTAssertEqual(unfitted.transformZScore([]), [])
        var constantStream = StreamingNormaliser()
        constantStream.fit([5, 5, 5])
        assertClose(constantStream.transformMinMax([5, 6]), [.nan, .nan])
        assertClose(normaliser.transformMinMax([1, .infinity]), [.nan, .nan])

        var transformer = ChunkedTransformer(chunkSize: 4)!
        let first = transformer.process([1, 2, 3]) { chunk in
            for index in chunk.indices { chunk[index] += 1 }
        }
        XCTAssertEqual(Array(first), [2, 3, 4])
        _ = transformer.process([10, 20, 30, 40]) { _ in } // warm to full chunk
        let capacity = transformer.bufferCapacity
        XCTAssertGreaterThanOrEqual(capacity, 4)
        _ = transformer.process([10, 20, 30, 40]) { chunk in
            Normalisation.minMaxNormaliseInPlace(&chunk)
        }
        XCTAssertEqual(transformer.bufferCapacity, capacity)

        var whole = values
        transformer.processInPlace(&whole) { chunk in
            Normalisation.sigmoidInPlace(&chunk)
        }
        assertClose(whole, values.map { Normalisation.sigmoid(number: $0) })
        XCTAssertNil(ChunkedTransformer(chunkSize: 0))
    }

    func testFusedMatchesStaged() {
        let values = sample(count: 5_000)
        assertClose(
            Normalisation.fusedMinMaxSigmoid(values),
            Normalisation.minMaxNormalised(values).map {
                Normalisation.sigmoid(number: $0)
            })
        assertClose(
            Normalisation.fusedZScoreSigmoid(values),
            Normalisation.zScoreNormalised(values).map {
                Normalisation.sigmoid(number: $0)
            }, accuracy: 1e-9)
        assertClose(
            Normalisation.fusedZScoreTanh(values),
            Normalisation.zScoreNormalised(values).map {
                Normalisation.tanh(number: $0)
            }, accuracy: 1e-9)
        assertClose(
            Normalisation.fusedZScoreClamped(values, limit: 2),
            Normalisation.clippedZScoreNormalised(values, limit: 2),
            accuracy: 1e-9)
        // Generic fused with a caller-chosen follow-up.
        assertClose(
            Normalisation.fusedMinMaxNormalised(values) { $0 * 100 },
            Normalisation.minMaxNormalised(values).map { $0 * 100 })
        assertClose(
            Normalisation.fusedZScoreNormalised(values) { $0 * $0 },
            Normalisation.zScoreNormalised(values).map { $0 * $0 },
            accuracy: 1e-6)

        var inPlace = values
        Normalisation.fusedZScoreSigmoidInPlace(
            &inPlace, execution: .parallel(workers: 4, threshold: 1))
        assertClose(inPlace, Normalisation.fusedZScoreSigmoid(values),
                    accuracy: 1e-9)
        var inPlaceMinMax = values
        Normalisation.fusedMinMaxSigmoidInPlace(&inPlaceMinMax)
        assertClose(inPlaceMinMax, Normalisation.fusedMinMaxSigmoid(values))

        assertClose(Normalisation.fusedZScoreClamped([1, 2], limit: 0),
                    [.nan, .nan])
        assertClose(Normalisation.fusedMinMaxSigmoid([5, 5]), [.nan, .nan])
        XCTAssertEqual(Normalisation.fusedZScoreTanh([]), [])
    }

    func testFloatNativeAndSIMD() {
        let doubles = [10.0, 20, 30, 60, -5, 42]
        let floats = doubles.map(Float.init)

        assertCloseFloat(Normalisation.minMaxNormalisedFloatNative(floats),
                         Normalisation.minMaxNormalised(doubles))
        assertCloseFloat(Normalisation.zScoreNormalisedFloatNative(floats),
                         Normalisation.zScoreNormalised(doubles))
        assertCloseFloat(Normalisation.softmaxFloatNative(floats),
                         Normalisation.softmax(doubles))
        assertCloseFloat(Normalisation.sigmoidFloatNative(floats),
                         doubles.map { Normalisation.sigmoid(number: $0) })
        XCTAssertEqual(Normalisation.sigmoidFloatNative(number: 0), 0.5)
        XCTAssertEqual(Normalisation.sigmoidFloatNative(number: .infinity), 1)

        var inPlace = floats
        Normalisation.minMaxNormaliseFloatInPlace(
            &inPlace, execution: .parallel(workers: 2, threshold: 1))
        assertCloseFloat(inPlace, Normalisation.minMaxNormalised(doubles))
        var inPlaceZ = floats
        Normalisation.zScoreNormaliseFloatInPlace(&inPlaceZ)
        assertCloseFloat(inPlaceZ, Normalisation.zScoreNormalised(doubles))
        var inPlaceSoftmax: [Float] = [1, 2, 3]
        Normalisation.softmaxFloatInPlace(&inPlaceSoftmax)
        assertCloseFloat(inPlaceSoftmax, Normalisation.softmax([1, 2, 3]))
        var inPlaceSigmoid: [Float] = [-2, 0, 2]
        Normalisation.sigmoidFloatInPlace(&inPlaceSigmoid)
        assertCloseFloat(inPlaceSigmoid,
                         [-2.0, 0, 2].map { Normalisation.sigmoid(number: $0) })

        assertCloseFloat(Normalisation.minMaxNormalisedFloatNative([5, 5]),
                         [.nan, .nan])
        assertCloseFloat(Normalisation.zScoreNormalisedFloatNative([0, 0]),
                         [.nan, .nan])
        assertCloseFloat(Normalisation.softmaxFloatNative([1, .nan]),
                         [.nan, .nan])
        XCTAssertEqual(Normalisation.minMaxNormalisedFloatNative([]), [])

        // SIMD lanes match the scalar contracts, tails included.
        let scaled = Normalisation.scale(
            SIMD8<Float>(0, 10, 20, 30, 40, 50, 60, 70),
            minMeasure: 0, maxMeasure: 70, minScale: 0, maxScale: 1)
        XCTAssertEqual(scaled[0], 0)
        XCTAssertEqual(scaled[7], 1)
        XCTAssertEqual(scaled[3], Float(30) / 70, accuracy: 1e-7)
        let degenerate = Normalisation.scale(
            SIMD8<Float>(repeating: 1),
            minMeasure: 5, maxMeasure: 5, minScale: 0, maxScale: 1)
        XCTAssertTrue(degenerate[0].isNaN)
        let constantScale = Normalisation.scale(
            SIMD8<Float>(repeating: 1),
            minMeasure: 0, maxMeasure: 1, minScale: 3, maxScale: 3)
        XCTAssertEqual(constantScale[0], 3)

        let sigmoid8 = Normalisation.sigmoid(SIMD8<Float>(-2, -1, 0, 1, 2, 3, 4, 5))
        XCTAssertEqual(sigmoid8[2], 0.5)
        XCTAssertEqual(Double(sigmoid8[4]),
                       Normalisation.sigmoid(number: 2), accuracy: 1e-6)
        let sigmoid4 = Normalisation.sigmoid(SIMD4<Float>(0, 1, 2, 3))
        XCTAssertEqual(sigmoid4.x, 0.5)

        var linear = [1.0, 2, 3, 4, 5, 6, 7]
        Normalisation.linearTransformSIMDInPlace(&linear, offset: 1, factor: 2)
        XCTAssertEqual(linear, [0, 2, 4, 6, 8, 10, 12])
        var linearFloat: [Float] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
        Normalisation.linearTransformSIMDInPlace(
            &linearFloat, offset: 1, factor: 2,
            execution: .parallel(workers: 2, threshold: 1))
        XCTAssertEqual(linearFloat, [0, 2, 4, 6, 8, 10, 12, 14, 16, 18])
        var invalid = [1.0, 2]
        Normalisation.linearTransformSIMDInPlace(
            &invalid, offset: .nan, factor: 1)
        assertClose(invalid, [.nan, .nan])
    }
}
