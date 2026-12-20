import XCTest
@testable import SwiftNormalisation

/// Every number quoted in docs/EXAMPLES.md and the new README sections
/// is asserted here, so the documentation cannot drift from the code.
final class DocumentationExamplesTests: XCTestCase {
    private func assertClose(_ actual: [Double], _ expected: [Double],
                             accuracy: Double = 1e-9, file: StaticString = #filePath,
                             line: UInt = #line) {
        XCTAssertEqual(actual.count, expected.count, file: file, line: line)
        for (a, e) in zip(actual, expected) {
            XCTAssertEqual(a, e, accuracy: accuracy, file: file, line: line)
        }
    }

    // MARK: Worked examples

    func testExamScoreAboveRubric() {
        XCTAssertEqual(Normalisation.scaleFrom0To100(number: 110, measureRange: 80...100), 150)
        XCTAssertEqual(Normalisation.clampedScaleFrom0To1(number: 110, from: 80, to: 100), 1)
    }

    func testScrollFadeReversedBounds() {
        // Header opacity: 1 at offset 0, 0 at offset 200.
        XCTAssertEqual(Normalisation.clampedScale(number: 50, minMeasure: 0, maxMeasure: 200,
                                                  minScale: 1, maxScale: 0), 0.75)
        XCTAssertEqual(Normalisation.smoothstep(number: 100, from: 0, to: 200), 0.5)
    }

    func testSensorTemperatureZScore() {
        // 31°C against a room averaging 22°C with sd 3: three sigmas hot.
        XCTAssertEqual(Normalisation.zScore(number: 31, mean: 22, standardDeviation: 3), 3)
        XCTAssertEqual(Normalisation.sigmoid(number: 3), 0.9525741268224334, accuracy: 1e-12)
    }

    func testFileSizesLogScale() {
        // Equal ratios, equal steps: 10, 100, 1000 sit at 0, 0.5, 1.
        for (value, expected) in [(10.0, 0.0), (100.0, 0.5), (1000.0, 1.0)] {
            XCTAssertEqual(Normalisation.logarithmicScale(
                number: value, minMeasure: 10, maxMeasure: 1000,
                minScale: 0, maxScale: 1), expected, accuracy: 1e-12)
        }
    }

    func testOutlierSquashesMinMaxButNotRobust() {
        let salaries = [40.0, 45, 50, 55, 60, 500]
        let minMax = Normalisation.minMaxNormalised(salaries)
        XCTAssertLessThan(minMax[4], 0.05) // 60k reads as "almost minimum"
        let robust = Normalisation.robustNormalised(salaries)
        XCTAssertGreaterThan(robust[4], 0.5) // median/IQR keeps the spread
    }

    func testProbabilitiesAndSparsemax() {
        assertClose(Normalisation.probabilityNormalised([1, 1, 2]), [0.25, 0.25, 0.5])
        let sparse = Normalisation.sparsemax([2, 1, -1])
        XCTAssertEqual(sparse[2], 0) // exact zero, unlike softmax
        XCTAssertEqual(sparse.reduce(0, +), 1, accuracy: 1e-12)
    }

    func testAudioPeakAndIndexedGrowth() {
        assertClose(Normalisation.peakNormalised([0.25, -0.5, 0.1], targetPeak: 1),
                    [0.5, -1, 0.2])
        assertClose(Normalisation.indexed([200, 220, 180]), [100, 110, 90])
    }

    func testAnglesWrap() {
        XCTAssertEqual(Normalisation.normalisedAngleDegrees(370), 10)
        XCTAssertEqual(Normalisation.signedAngleDegrees(350), -10)
        XCTAssertEqual(Normalisation.cyclicDifference(from: 350, to: 10, period: 360), 20)
    }

    func testFittedScalerExtrapolatesAndInverts() throws {
        let scaler = try XCTUnwrap(MinMaxScaler(fitting: [10, 20, 30]))
        XCTAssertEqual(scaler.transform(40), 1.5) // new data may exceed 0...1
        XCTAssertEqual(scaler.inverseTransform(1.5), 40)
    }

    func testNaNPolicies() {
        let data = [0.0, 10, .nan, 20]
        let ignored = Normalisation.minMaxNormalised(data, nanPolicy: .ignore)
        XCTAssertEqual(ignored[0], 0); XCTAssertEqual(ignored[3], 1)
        XCTAssertTrue(ignored[2].isNaN)
        assertClose(Normalisation.minMaxNormalised(data, nanPolicy: .imputeMedian),
                    [0, 0.5, 0.5, 1])
    }

    func testStreamingMatchesBatch() {
        let data = (0..<10_000).map { Double(($0 * 37) % 1000) }
        var streaming = StreamingNormaliser()
        Normalisation.forEachChunk(data, chunkSize: 1024) { streaming.fit(chunk: $0) }
        assertClose(streaming.transformMinMax(data),
                    Normalisation.minMaxNormalised(data), accuracy: 1e-12)
    }

    func testOnlineStatisticsMergeAndIgnoredCount() {
        var a = OnlineStatistics(); a.update([1, 2, 3])
        var b = OnlineStatistics(); b.update([.nan, .infinity])
        let merged = a.merged(with: b)
        XCTAssertEqual(merged.count, 3)
        XCTAssertEqual(merged.ignoredCount, 2)
        XCTAssertEqual(merged.mean, 2)
    }

    func testDecodedEmptyQuantileScalerDoesNotTrap() throws {
        let json = #"{"sortedTrainingValues":[]}"#.data(using: .utf8)!
        let scaler = try JSONDecoder().decode(QuantileScaler.self, from: json)
        XCTAssertTrue(scaler.transform(1).isNaN)
        XCTAssertTrue(scaler.inverseTransform(0.5).isNaN)
    }

    // MARK: Properties (seeded, deterministic)

    private func seeded(_ count: Int) -> [Double] {
        var seed: UInt64 = 88172645463325252
        return (0..<count).map { _ in
            seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17
            return Double(seed % 100000) / 100.0 - 500
        }
    }

    func testMonotonicityAndBounds() {
        let data = seeded(5_000).sorted()
        let scaled = Normalisation.minMaxNormalised(data)
        XCTAssertEqual(scaled.first!, 0, accuracy: 1e-12)
        XCTAssertEqual(scaled.last!, 1, accuracy: 1e-12)
        for (a, b) in zip(scaled, scaled.dropFirst()) { XCTAssertLessThanOrEqual(a, b) }
        for value in Normalisation.sigmoid(data, execution: .serial) {
            XCTAssertGreaterThanOrEqual(value, 0); XCTAssertLessThanOrEqual(value, 1)
        }
    }

    func testSoftmaxSumsToOneAndZScoreMoments() {
        let data = seeded(5_000)
        XCTAssertEqual(Normalisation.softmax(data).reduce(0, +), 1, accuracy: 1e-9)
        let z = Normalisation.zScoreNormalised(data)
        XCTAssertEqual(Normalisation.mean(z), 0, accuracy: 1e-9)
        XCTAssertEqual(Normalisation.standardDeviation(z), 1, accuracy: 1e-9)
    }

    func testInverseRoundTrips() {
        for x in [-3.0, -0.5, 0, 0.7, 4] {
            XCTAssertEqual(Normalisation.logit(probability: Normalisation.sigmoid(number: x)),
                           x, accuracy: 1e-9)
            XCTAssertEqual(Normalisation.inverseZScore(
                number: Normalisation.zScore(number: x, mean: 10, standardDeviation: 2),
                mean: 10, standardDeviation: 2), x, accuracy: 1e-12)
        }
    }

    func testStrategyEquivalence() {
        let data = seeded(50_000) // above the parallel threshold
        let allocating = Normalisation.minMaxNormalised(data)
        var inPlace = data
        Normalisation.minMaxNormaliseInPlace(&inPlace, execution: .parallel())
        XCTAssertEqual(inPlace, allocating) // bitwise for min-max
        XCTAssertEqual(Normalisation.parallelMinMaxNormalised(data), allocating)
        assertClose(Normalisation.minMaxNormalised(data, memory: .streaming(chunkSize: 4096)),
                    allocating, accuracy: 1e-12)
        assertClose(Normalisation.fusedZScoreSigmoid(data),
                    Normalisation.zScoreNormalised(data).map { Normalisation.sigmoid(number: $0) },
                    accuracy: 1e-12)
    }

    func testRankTiesShareAndConstantContracts() {
        assertClose(Normalisation.rankNormalised([10, 20, 20, 40]),
                    [0, 0.5, 0.5, 1])
        XCTAssertTrue(Normalisation.minMaxNormalised([7, 7]).allSatisfy(\.isNaN))
        XCTAssertEqual(Normalisation.l2Normalised([0, 0]), [0, 0])
        XCTAssertEqual(Normalisation.softmax([5, 5]), [0.5, 0.5])
    }
}
