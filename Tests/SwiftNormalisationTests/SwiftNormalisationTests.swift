
import Foundation
import XCTest
import SnapshotTesting
import SwiftNormalisation

final class NormalisationScaleNumberTests: XCTestCase {

    override func setUpWithError() throws {
        try super.setUpWithError()
        isRecording = false
    }

    override func tearDownWithError() throws {
        isRecording = false
        try super.tearDownWithError()
    }

    func test_scale_form80_100_to_0_100() {

        // Arrange
        let inputs: [Double] = Array(80...100).map( Double.init )

        // Act
        let normalised = inputs
            .map { number in
                Normalisation
                    .scale(
                        number: number,
                        minMeasure: 80,
                        maxMeasure: 100,
                        minScale: 0,
                        maxScale: 100
                    )
            }

        // Assert
        assertSnapshot(
            matching: Array(zip(inputs, normalised)).map { "\(max2Trailing: $0) was scaled to: \(max2Trailing: $1)" },
            as: .dump
        )
    }

    func test_scale_form0_100_to_0_100() {

        // Arrange
        let measureRange = 0...100
        let inputs: [Double] = Array(measureRange).map( Double.init )

        // Act
        let normalised = inputs
            .map { number in
                Normalisation
                    .scale(
                        number: number,
                        minMeasure: Double(measureRange.min()!),
                        maxMeasure: Double(measureRange.max()!),
                        minScale: 0,
                        maxScale: 100
                    )
            }

        // Assert
        assertSnapshot(
            matching: Array(zip(inputs, normalised)).map { "\(max2Trailing: $0) was scaled to: \(max2Trailing: $1)" },
            as: .dump
        )
    }

    func test_scale_formMinus100_100_to_minus100_100() {
        // Arrange
        let measureRange = -100...100
        let inputs: [Double] = Array(measureRange).map( Double.init )

        // Act
        let normalised = inputs
            .map { number in
                Normalisation
                    .scale(
                        number: number,
                        minMeasure: Double(measureRange.min()!),
                        maxMeasure: Double(measureRange.max()!),
                        minScale: -100,
                        maxScale: 100
                    )
            }

        // Assert
        assertSnapshot(
            matching: Array(zip(inputs, normalised)).map { "\(max2Trailing: $0) was scaled to: \(max2Trailing: $1)" },
            as: .dump
        )
    }

    func test_scale_formMinus100_100_to_0_200() {
        // Arrange
        let measureRange = -100...100
        let inputs: [Double] = Array(measureRange).map( Double.init )

        // Act
        let normalised = inputs
            .map { number in
                Normalisation
                    .scale(
                        number: number,
                        minMeasure: Double(measureRange.min()!),
                        maxMeasure: Double(measureRange.max()!),
                        minScale: 0,
                        maxScale: 200
                    )
            }

        // Assert
        assertSnapshot(
            matching: Array(zip(inputs, normalised)).map { "\(max2Trailing: $0) was scaled to: \(max2Trailing: $1)" },
            as: .dump
        )
    }
}

final class NormalisationContractTests: XCTestCase {

    private let accuracy = 1e-12

    func test_endpointsAndMidpointWithFractionalBounds() {
        XCTAssertEqual(
            Normalisation.scale(number: 0.5, minMeasure: 0.5, maxMeasure: 2.5, minScale: -1.5, maxScale: 3.5),
            -1.5, accuracy: accuracy)
        XCTAssertEqual(
            Normalisation.scale(number: 2.5, minMeasure: 0.5, maxMeasure: 2.5, minScale: -1.5, maxScale: 3.5),
            3.5, accuracy: accuracy)
        XCTAssertEqual(
            Normalisation.scale(number: 1.5, minMeasure: 0.5, maxMeasure: 2.5, minScale: -1.5, maxScale: 3.5),
            1.0, accuracy: accuracy)
        // A third of the way through a fractional range: not a round number,
        // so this pins the formula itself, not a formatted snapshot.
        XCTAssertEqual(
            Normalisation.scale(number: 1.0 / 3.0, minMeasure: 0, maxMeasure: 1, minScale: 0, maxScale: 1),
            1.0 / 3.0, accuracy: accuracy)
        XCTAssertEqual(
            Normalisation.scale(number: 0.7, minMeasure: -0.2, maxMeasure: 1.1, minScale: 10, maxScale: 20),
            10 + 10 * (0.9 / 1.3), accuracy: accuracy)
    }

    func test_identityOnSameRange() {
        for value in [-2.5, -0.1, 0.0, 0.333, 7.25] {
            XCTAssertEqual(
                Normalisation.scale(number: value, minMeasure: -2.5, maxMeasure: 7.25, minScale: -2.5, maxScale: 7.25),
                value, accuracy: accuracy)
        }
    }

    func test_reversedMeasureRange() {
        // minMeasure > maxMeasure: the mapping runs backwards.
        XCTAssertEqual(
            Normalisation.scale(number: 100, minMeasure: 100, maxMeasure: 0, minScale: 0, maxScale: 1),
            0, accuracy: accuracy)
        XCTAssertEqual(
            Normalisation.scale(number: 0, minMeasure: 100, maxMeasure: 0, minScale: 0, maxScale: 1),
            1, accuracy: accuracy)
        XCTAssertEqual(
            Normalisation.scale(number: 25, minMeasure: 100, maxMeasure: 0, minScale: 0, maxScale: 1),
            0.75, accuracy: accuracy)
    }

    func test_reversedScaleRange() {
        XCTAssertEqual(
            Normalisation.scale(number: 0, minMeasure: 0, maxMeasure: 10, minScale: 100, maxScale: 0),
            100, accuracy: accuracy)
        XCTAssertEqual(
            Normalisation.scale(number: 10, minMeasure: 0, maxMeasure: 10, minScale: 100, maxScale: 0),
            0, accuracy: accuracy)
        XCTAssertEqual(
            Normalisation.scale(number: 2.5, minMeasure: 0, maxMeasure: 10, minScale: 100, maxScale: 0),
            75, accuracy: accuracy)
    }

    func test_bothRangesReversed() {
        XCTAssertEqual(
            Normalisation.scale(number: 10, minMeasure: 10, maxMeasure: 0, minScale: 100, maxScale: 0),
            100, accuracy: accuracy)
        XCTAssertEqual(
            Normalisation.scale(number: 0, minMeasure: 10, maxMeasure: 0, minScale: 100, maxScale: 0),
            0, accuracy: accuracy)
        XCTAssertEqual(
            Normalisation.scale(number: 2.5, minMeasure: 10, maxMeasure: 0, minScale: 100, maxScale: 0),
            25, accuracy: accuracy)
    }

    func test_outOfRangeValuesExtrapolateWithoutClamping() {
        XCTAssertEqual(
            Normalisation.scale(number: -10, minMeasure: 0, maxMeasure: 10, minScale: 0, maxScale: 100),
            -100, accuracy: accuracy)
        XCTAssertEqual(
            Normalisation.scale(number: 15, minMeasure: 0, maxMeasure: 10, minScale: 0, maxScale: 100),
            150, accuracy: accuracy)
        // Extrapolation follows the orientation of a reversed scale too.
        XCTAssertEqual(
            Normalisation.scale(number: 15, minMeasure: 0, maxMeasure: 10, minScale: 100, maxScale: 0),
            -50, accuracy: accuracy)
        XCTAssertEqual(
            Normalisation.scale(number: -10, minMeasure: 0, maxMeasure: 10, minScale: 100, maxScale: 0),
            200, accuracy: accuracy)
    }

    func test_degenerateMeasureRangeIsNaN() {
        for value in [4.0, 5.0, 6.0] {
            XCTAssertTrue(
                Normalisation.scale(number: value, minMeasure: 5, maxMeasure: 5, minScale: 0, maxScale: 100).isNaN,
                "degenerate measure range must give NaN for number \(value), not NaN/inf depending on position")
        }
        XCTAssertTrue(Normalisation.scaleFrom0To1(number: 5, from: 5, to: 5).isNaN)
        XCTAssertTrue(Normalisation.scaleFrom0To100(number: 5, measureRange: 5...5).isNaN)
        XCTAssertTrue(Normalisation.scaleFrom0To100(number: 6, measureRange: 5...5).isNaN)
    }

    func test_degenerateScaleRangeIsConstant() {
        for value in [-100.0, 0.0, 5.0, 100.0] {
            XCTAssertEqual(
                Normalisation.scale(number: value, minMeasure: 0, maxMeasure: 10, minScale: 42, maxScale: 42),
                42, accuracy: accuracy)
        }
        // The constant wins even over a degenerate measure range.
        XCTAssertEqual(
            Normalisation.scale(number: 5, minMeasure: 5, maxMeasure: 5, minScale: 42, maxScale: 42),
            42, accuracy: accuracy)
    }

    func test_scaleFrom0To1() {
        XCTAssertEqual(Normalisation.scaleFrom0To1(number: 80, from: 80, to: 100), 0, accuracy: accuracy)
        XCTAssertEqual(Normalisation.scaleFrom0To1(number: 100, from: 80, to: 100), 1, accuracy: accuracy)
        XCTAssertEqual(Normalisation.scaleFrom0To1(number: 90, from: 80, to: 100), 0.5, accuracy: accuracy)
        XCTAssertEqual(Normalisation.scaleFrom0To1(number: 85.5, from: 80, to: 100), 0.275, accuracy: accuracy)
        // No clamping, and reversed bounds reverse the mapping.
        XCTAssertEqual(Normalisation.scaleFrom0To1(number: 110, from: 80, to: 100), 1.5, accuracy: accuracy)
        XCTAssertEqual(Normalisation.scaleFrom0To1(number: 70, from: 80, to: 100), -0.5, accuracy: accuracy)
        XCTAssertEqual(Normalisation.scaleFrom0To1(number: 90, from: 100, to: 80), 0.5, accuracy: accuracy)
        XCTAssertEqual(Normalisation.scaleFrom0To1(number: 100, from: 100, to: 80), 0, accuracy: accuracy)
    }

    func test_scaleFrom0To100() {
        XCTAssertEqual(Normalisation.scaleFrom0To100(number: 80, measureRange: 80...100), 0, accuracy: accuracy)
        XCTAssertEqual(Normalisation.scaleFrom0To100(number: 100, measureRange: 80...100), 100, accuracy: accuracy)
        XCTAssertEqual(Normalisation.scaleFrom0To100(number: 90, measureRange: 80...100), 50, accuracy: accuracy)
        XCTAssertEqual(Normalisation.scaleFrom0To100(number: 85.5, measureRange: 80...100), 27.5, accuracy: accuracy)
        XCTAssertEqual(Normalisation.scaleFrom0To100(number: 110, measureRange: 80...100), 150, accuracy: accuracy)
        XCTAssertEqual(Normalisation.scaleFrom0To100(number: 70, measureRange: 80...100), -50, accuracy: accuracy)
        XCTAssertEqual(
            Normalisation.scaleFrom0To100(number: 0.25, measureRange: -0.5...1.5),
            37.5, accuracy: accuracy)
    }

    func test_helpersAgreeWithScale() {
        for value in [-20.0, 0.0, 33.3, 80.0, 100.0, 140.0] {
            XCTAssertEqual(
                Normalisation.scaleFrom0To100(number: value, measureRange: 80...100),
                100 * Normalisation.scaleFrom0To1(number: value, from: 80, to: 100),
                accuracy: accuracy)
            XCTAssertEqual(
                Normalisation.scaleFrom0To1(number: value, from: 80, to: 100),
                Normalisation.scale(number: value, minMeasure: 80, maxMeasure: 100, minScale: 0, maxScale: 1),
                accuracy: accuracy)
        }
    }

    func test_monotonicity() {
        let inputs = stride(from: -10.0, through: 20.0, by: 0.5)
        let ascending = inputs.map {
            Normalisation.scale(number: $0, minMeasure: 0, maxMeasure: 10, minScale: 0, maxScale: 100)
        }
        XCTAssertEqual(ascending, ascending.sorted())
        let descending = inputs.map {
            Normalisation.scale(number: $0, minMeasure: 0, maxMeasure: 10, minScale: 100, maxScale: 0)
        }
        XCTAssertEqual(descending, descending.sorted(by: >))
    }

    func test_nonFiniteInputsPropagate() {
        XCTAssertTrue(
            Normalisation.scale(number: .nan, minMeasure: 0, maxMeasure: 10, minScale: 0, maxScale: 100).isNaN)
        XCTAssertEqual(
            Normalisation.scale(number: .infinity, minMeasure: 0, maxMeasure: 10, minScale: 0, maxScale: 100),
            .infinity)
        XCTAssertEqual(
            Normalisation.scale(number: .infinity, minMeasure: 0, maxMeasure: 10, minScale: 100, maxScale: 0),
            -.infinity)
        XCTAssertTrue(
            Normalisation.scale(number: 5, minMeasure: .nan, maxMeasure: 10, minScale: 0, maxScale: 100).isNaN)
    }
}

final class NormalisationMethodsTests: XCTestCase {

    private let accuracy = 1e-12

    func test_clampedScale() {
        // Inside the range it agrees with scale.
        XCTAssertEqual(
            Normalisation.clampedScale(number: 90, minMeasure: 80, maxMeasure: 100, minScale: 0, maxScale: 100),
            50, accuracy: accuracy)
        // Outside it stops at the bounds instead of extrapolating.
        XCTAssertEqual(
            Normalisation.clampedScale(number: 110, minMeasure: 80, maxMeasure: 100, minScale: 0, maxScale: 100),
            100, accuracy: accuracy)
        XCTAssertEqual(
            Normalisation.clampedScale(number: 70, minMeasure: 80, maxMeasure: 100, minScale: 0, maxScale: 100),
            0, accuracy: accuracy)
        // Reversed scale: the clamp bounds follow the scale, not the input.
        XCTAssertEqual(
            Normalisation.clampedScale(number: 15, minMeasure: 0, maxMeasure: 10, minScale: 100, maxScale: 0),
            0, accuracy: accuracy)
        XCTAssertEqual(
            Normalisation.clampedScale(number: -5, minMeasure: 0, maxMeasure: 10, minScale: 100, maxScale: 0),
            100, accuracy: accuracy)
        // Reversed measure range.
        XCTAssertEqual(
            Normalisation.clampedScale(number: 110, minMeasure: 100, maxMeasure: 80, minScale: 0, maxScale: 100),
            0, accuracy: accuracy)
        // Degenerate ranges keep the scale contract; clamping does not
        // turn NaN into a bound.
        XCTAssertTrue(
            Normalisation.clampedScale(number: 5, minMeasure: 5, maxMeasure: 5, minScale: 0, maxScale: 100).isNaN)
        XCTAssertEqual(
            Normalisation.clampedScale(number: 5, minMeasure: 0, maxMeasure: 10, minScale: 42, maxScale: 42),
            42, accuracy: accuracy)
        // Infinities clamp to the corresponding bound; NaN stays NaN.
        XCTAssertEqual(
            Normalisation.clampedScale(number: .infinity, minMeasure: 0, maxMeasure: 10, minScale: 0, maxScale: 100),
            100, accuracy: accuracy)
        XCTAssertEqual(
            Normalisation.clampedScale(number: -.infinity, minMeasure: 0, maxMeasure: 10, minScale: 0, maxScale: 100),
            0, accuracy: accuracy)
        XCTAssertTrue(
            Normalisation.clampedScale(number: .nan, minMeasure: 0, maxMeasure: 10, minScale: 0, maxScale: 100).isNaN)
    }

    func test_clampedHelpers() {
        XCTAssertEqual(Normalisation.clampedScaleFrom0To1(number: 90, from: 80, to: 100), 0.5, accuracy: accuracy)
        XCTAssertEqual(Normalisation.clampedScaleFrom0To1(number: 110, from: 80, to: 100), 1, accuracy: accuracy)
        XCTAssertEqual(Normalisation.clampedScaleFrom0To1(number: 70, from: 80, to: 100), 0, accuracy: accuracy)
        XCTAssertEqual(Normalisation.clampedScaleFrom0To1(number: 110, from: 100, to: 80), 0, accuracy: accuracy)
        XCTAssertTrue(Normalisation.clampedScaleFrom0To1(number: 5, from: 5, to: 5).isNaN)

        XCTAssertEqual(Normalisation.clampedScaleFrom0To100(number: 90, measureRange: 80...100), 50, accuracy: accuracy)
        XCTAssertEqual(Normalisation.clampedScaleFrom0To100(number: 110, measureRange: 80...100), 100, accuracy: accuracy)
        XCTAssertEqual(Normalisation.clampedScaleFrom0To100(number: 70, measureRange: 80...100), 0, accuracy: accuracy)
        XCTAssertTrue(Normalisation.clampedScaleFrom0To100(number: 5, measureRange: 5...5).isNaN)
    }

    func test_zScore() {
        XCTAssertEqual(Normalisation.zScore(number: 10, mean: 10, standardDeviation: 2), 0, accuracy: accuracy)
        XCTAssertEqual(Normalisation.zScore(number: 14, mean: 10, standardDeviation: 2), 2, accuracy: accuracy)
        XCTAssertEqual(Normalisation.zScore(number: 7, mean: 10, standardDeviation: 2), -1.5, accuracy: accuracy)
        // No positive scale, no score — even at the mean.
        XCTAssertTrue(Normalisation.zScore(number: 10, mean: 10, standardDeviation: 0).isNaN)
        XCTAssertTrue(Normalisation.zScore(number: 12, mean: 10, standardDeviation: 0).isNaN)
        XCTAssertTrue(Normalisation.zScore(number: 12, mean: 10, standardDeviation: -2).isNaN)
        XCTAssertTrue(Normalisation.zScore(number: 12, mean: 10, standardDeviation: .nan).isNaN)
        XCTAssertEqual(Normalisation.zScore(number: 12, mean: 10, standardDeviation: .infinity), 0, accuracy: accuracy)
        XCTAssertTrue(Normalisation.zScore(number: .nan, mean: 10, standardDeviation: 2).isNaN)
    }

    func test_sigmoid() {
        XCTAssertEqual(Normalisation.sigmoid(number: 0), 0.5, accuracy: accuracy)
        XCTAssertEqual(Normalisation.sigmoid(number: 1), 1 / (1 + exp(-1.0)), accuracy: accuracy)
        XCTAssertEqual(Normalisation.sigmoid(number: -1), 1 - Normalisation.sigmoid(number: 1), accuracy: accuracy)
        // Bounded and monotone, saturating without overflow.
        XCTAssertEqual(Normalisation.sigmoid(number: 1000), 1, accuracy: accuracy)
        XCTAssertEqual(Normalisation.sigmoid(number: -1000), 0, accuracy: accuracy)
        XCTAssertEqual(Normalisation.sigmoid(number: .infinity), 1, accuracy: accuracy)
        XCTAssertEqual(Normalisation.sigmoid(number: -.infinity), 0, accuracy: accuracy)
        XCTAssertTrue(Normalisation.sigmoid(number: .nan).isNaN)
        let inputs = stride(from: -10.0, through: 10.0, by: 0.5).map { Normalisation.sigmoid(number: $0) }
        XCTAssertEqual(inputs, inputs.sorted())
        XCTAssertTrue(inputs.allSatisfy { $0 > 0 && $0 < 1 })
    }

    func test_logarithmicScale() {
        // Equal ratios, equal steps: 1, 10, 100, 1000 over 1...1000.
        XCTAssertEqual(
            Normalisation.logarithmicScale(number: 1, minMeasure: 1, maxMeasure: 1000, minScale: 0, maxScale: 3),
            0, accuracy: accuracy)
        XCTAssertEqual(
            Normalisation.logarithmicScale(number: 10, minMeasure: 1, maxMeasure: 1000, minScale: 0, maxScale: 3),
            1, accuracy: accuracy)
        XCTAssertEqual(
            Normalisation.logarithmicScale(number: 100, minMeasure: 1, maxMeasure: 1000, minScale: 0, maxScale: 3),
            2, accuracy: accuracy)
        XCTAssertEqual(
            Normalisation.logarithmicScale(number: 1000, minMeasure: 1, maxMeasure: 1000, minScale: 0, maxScale: 3),
            3, accuracy: accuracy)
        // Geometric midpoint maps to the scale midpoint, unlike linear.
        XCTAssertEqual(
            Normalisation.logarithmicScale(number: 10, minMeasure: 1, maxMeasure: 100, minScale: 0, maxScale: 100),
            50, accuracy: accuracy)
        // Reversed measure bounds reverse the mapping; no clamping.
        XCTAssertEqual(
            Normalisation.logarithmicScale(number: 10, minMeasure: 100, maxMeasure: 1, minScale: 0, maxScale: 100),
            50, accuracy: accuracy)
        XCTAssertEqual(
            Normalisation.logarithmicScale(number: 10000, minMeasure: 1, maxMeasure: 100, minScale: 0, maxScale: 2),
            4, accuracy: accuracy)
        // Non-positive inputs and degenerate measure range are NaN;
        // degenerate scale range is the constant, as in scale.
        XCTAssertTrue(
            Normalisation.logarithmicScale(number: 0, minMeasure: 1, maxMeasure: 100, minScale: 0, maxScale: 1).isNaN)
        XCTAssertTrue(
            Normalisation.logarithmicScale(number: -5, minMeasure: 1, maxMeasure: 100, minScale: 0, maxScale: 1).isNaN)
        XCTAssertTrue(
            Normalisation.logarithmicScale(number: 5, minMeasure: 0, maxMeasure: 100, minScale: 0, maxScale: 1).isNaN)
        XCTAssertTrue(
            Normalisation.logarithmicScale(number: 5, minMeasure: 5, maxMeasure: 5, minScale: 0, maxScale: 1).isNaN)
        XCTAssertEqual(
            Normalisation.logarithmicScale(number: 5, minMeasure: 1, maxMeasure: 100, minScale: 42, maxScale: 42),
            42, accuracy: accuracy)
    }

    func test_minMaxNormalised() {
        XCTAssertEqual(Normalisation.minMaxNormalised([]), [])
        let normalised = Normalisation.minMaxNormalised([10, 20, 30, 60])
        XCTAssertEqual(normalised.count, 4)
        XCTAssertEqual(normalised[0], 0, accuracy: accuracy)
        XCTAssertEqual(normalised[1], 0.2, accuracy: accuracy)
        XCTAssertEqual(normalised[2], 0.4, accuracy: accuracy)
        XCTAssertEqual(normalised[3], 1, accuracy: accuracy)
        // Order of the input is preserved, extremes included.
        XCTAssertEqual(
            Normalisation.minMaxNormalised([60, 10]),
            [1, 0])
        // Constant collection: no interval, all NaN.
        XCTAssertTrue(Normalisation.minMaxNormalised([7, 7, 7]).allSatisfy(\.isNaN))
        XCTAssertTrue(Normalisation.minMaxNormalised([7]).allSatisfy(\.isNaN))
        // Any non-finite element poisons the range.
        XCTAssertTrue(Normalisation.minMaxNormalised([1, .nan, 3]).allSatisfy(\.isNaN))
        XCTAssertTrue(Normalisation.minMaxNormalised([1, .infinity]).allSatisfy(\.isNaN))
    }

    func test_zScoreNormalised() {
        XCTAssertEqual(Normalisation.zScoreNormalised([]), [])
        // Mean 5, population standard deviation 2.
        let normalised = Normalisation.zScoreNormalised([2, 4, 4, 4, 5, 5, 7, 9])
        XCTAssertEqual(normalised.count, 8)
        XCTAssertEqual(normalised[0], -1.5, accuracy: accuracy)
        XCTAssertEqual(normalised[4], 0, accuracy: accuracy)
        XCTAssertEqual(normalised[7], 2, accuracy: accuracy)
        // Result has mean 0 and population standard deviation 1.
        let mean = normalised.reduce(0, +) / Double(normalised.count)
        XCTAssertEqual(mean, 0, accuracy: accuracy)
        let variance = normalised.map { ($0 - mean) * ($0 - mean) }.reduce(0, +) / Double(normalised.count)
        XCTAssertEqual(variance.squareRoot(), 1, accuracy: accuracy)
        // Constant and non-finite collections are all NaN.
        XCTAssertTrue(Normalisation.zScoreNormalised([7, 7, 7]).allSatisfy(\.isNaN))
        XCTAssertTrue(Normalisation.zScoreNormalised([1, .nan, 3]).allSatisfy(\.isNaN))
        XCTAssertTrue(Normalisation.zScoreNormalised([1, .infinity]).allSatisfy(\.isNaN))
        // Large values with a small spread do not overflow.
        let large = Normalisation.zScoreNormalised([1e308, 1e308])
        XCTAssertTrue(large.allSatisfy(\.isNaN)) // constant, not inf
    }

    /// Deterministic pseudo-random data, large enough to take the
    /// parallel path (above `Normalisation.parallelThreshold`).
    private func largeSample(count: Int = 100_003) -> [Double] {
        var seed: UInt64 = 88172645463325252
        return (0..<count).map { _ in
            seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17
            return Double(seed % 100000) / 100.0 - 500
        }
    }

    func test_parallelMinMaxNormalised_matchesSerialExactly() {
        let values = largeSample()
        let serial = Normalisation.minMaxNormalised(values)
        for workers in [0, 1, 2, 7] {
            XCTAssertEqual(
                Normalisation.parallelMinMaxNormalised(values, workers: workers),
                serial, "workers: \(workers)")
        }
        XCTAssertEqual(serial.min(), 0)
        XCTAssertEqual(serial.max(), 1)
    }

    func test_parallelZScoreNormalised_matchesSerialApproximately() {
        let values = largeSample()
        let serial = Normalisation.zScoreNormalised(values)
        for workers in [0, 1, 2, 7] {
            let parallel = Normalisation.parallelZScoreNormalised(values, workers: workers)
            XCTAssertEqual(parallel.count, serial.count)
            for (actual, expected) in zip(parallel, serial) {
                XCTAssertEqual(actual, expected, accuracy: 1e-9, "workers: \(workers)")
            }
        }
        // Deterministic for a fixed worker count.
        XCTAssertEqual(
            Normalisation.parallelZScoreNormalised(values, workers: 4),
            Normalisation.parallelZScoreNormalised(values, workers: 4))
    }

    func test_parallelSigmoid_matchesSerialExactly() {
        let values = largeSample()
        let serial = values.map { Normalisation.sigmoid(number: $0) }
        for workers in [0, 1, 3] {
            XCTAssertEqual(
                Normalisation.parallelSigmoid(values, workers: workers),
                serial, "workers: \(workers)")
        }
        XCTAssertEqual(Normalisation.parallelSigmoid([]), [])
        XCTAssertEqual(Normalisation.parallelSigmoid([0]), [0.5])
    }

    func test_parallelCollections_edgeCases() {
        // Below the threshold and empty: same contract as serial.
        XCTAssertEqual(Normalisation.parallelMinMaxNormalised([]), [])
        XCTAssertEqual(Normalisation.parallelZScoreNormalised([]), [])
        XCTAssertEqual(Normalisation.parallelMinMaxNormalised([60, 10]), [1, 0])
        // Constant and non-finite collections above the threshold.
        let constant = [Double](repeating: 7, count: 50_000)
        XCTAssertTrue(Normalisation.parallelMinMaxNormalised(constant).allSatisfy(\.isNaN))
        XCTAssertTrue(Normalisation.parallelZScoreNormalised(constant).allSatisfy(\.isNaN))
        var poisoned = largeSample(count: 50_000)
        poisoned[49_999] = .nan // in the last chunk
        XCTAssertTrue(Normalisation.parallelMinMaxNormalised(poisoned).allSatisfy(\.isNaN))
        XCTAssertTrue(Normalisation.parallelZScoreNormalised(poisoned).allSatisfy(\.isNaN))
        poisoned[49_999] = .infinity
        XCTAssertTrue(Normalisation.parallelZScoreNormalised(poisoned).allSatisfy(\.isNaN))
        // Extreme magnitudes overflow the chunk sums and fall back to the
        // serial Welford path: constant stays NaN, spread stays finite.
        let hugeConstant = [Double](repeating: 1e308, count: 50_000)
        XCTAssertTrue(Normalisation.parallelZScoreNormalised(hugeConstant).allSatisfy(\.isNaN))
        XCTAssertTrue(Normalisation.zScoreNormalised(hugeConstant).allSatisfy(\.isNaN))
    }
}


final class NormalisationMoreMethodsTests: XCTestCase {
    private let accuracy = 1e-12
    private func assertArray(_ actual: [Double], _ expected: [Double], accuracy: Double = 1e-12) {
        XCTAssertEqual(actual.count, expected.count)
        for (a, e) in zip(actual, expected) { XCTAssertEqual(a, e, accuracy: accuracy) }
    }
    private func largeSample(count: Int = 100_003) -> [Double] {
        var seed: UInt64 = 88172645463325252
        return (0..<count).map { _ in
            seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17
            return Double(seed % 100000) / 100.0 + 0.5
        }
    }

    func test_softClamps() {
        XCTAssertEqual(Normalisation.tanh(number: 0), 0, accuracy: accuracy)
        XCTAssertEqual(Normalisation.tanh(number: .infinity), 1, accuracy: accuracy)
        XCTAssertEqual(Normalisation.softsign(number: 1), 0.5, accuracy: accuracy)
        XCTAssertEqual(Normalisation.softsign(number: -3), -0.75, accuracy: accuracy)
        XCTAssertEqual(Normalisation.softsign(number: .infinity), 1, accuracy: accuracy)
        XCTAssertEqual(Normalisation.arctanNormalised(number: 0), 0.5, accuracy: accuracy)
        XCTAssertEqual(Normalisation.arctanNormalised(number: 1), 0.75, accuracy: accuracy)
        XCTAssertEqual(Normalisation.arctanNormalised(number: .infinity), 1, accuracy: accuracy)
        XCTAssertTrue(Normalisation.softsign(number: .nan).isNaN)
    }

    func test_robustAndQuantile() {
        XCTAssertEqual(Normalisation.quantile([1, 2, 3, 4], probability: 0.5), 2.5, accuracy: accuracy)
        XCTAssertEqual(Normalisation.quantile([1, 2, 3, 4], probability: 0.25), 1.75, accuracy: accuracy)
        XCTAssertTrue(Normalisation.quantile([], probability: 0.5).isNaN)
        XCTAssertTrue(Normalisation.quantile([1], probability: 1.1).isNaN)
        // Median 3, IQR 2 for 1...5; outlier barely matters.
        assertArray(Normalisation.robustNormalised([1, 2, 3, 4, 5]), [-1, -0.5, 0, 0.5, 1])
        XCTAssertEqual(Normalisation.robustScale(number: 5, median: 3, interquartileRange: 2), 1, accuracy: accuracy)
        XCTAssertTrue(Normalisation.robustScale(number: 5, median: 3, interquartileRange: 0).isNaN)
        XCTAssertTrue(Normalisation.robustNormalised([7, 7, 7]).allSatisfy(\.isNaN))
        XCTAssertEqual(Normalisation.robustNormalised([]), [])
    }

    func test_winsorised() {
        assertArray(
            Normalisation.winsorised([0, 10, 20, 30, 100], lowerQuantile: 0, upperQuantile: 0.75),
            [0, 10, 20, 30, 30])
        assertArray(
            Normalisation.winsorisedMinMaxNormalised([0, 10, 20, 30, 100], lowerQuantile: 0, upperQuantile: 0.75),
            [0, 1.0 / 3, 2.0 / 3, 1, 1])
        XCTAssertTrue(Normalisation.winsorised([1, 2], lowerQuantile: 0.9, upperQuantile: 0.1).allSatisfy(\.isNaN))
        XCTAssertTrue(Normalisation.winsorisedMinMaxNormalised([7, 7]).allSatisfy(\.isNaN))
        XCTAssertEqual(Normalisation.winsorised([]), [])
    }

    func test_rankAndQuantileTransforms() {
        assertArray(Normalisation.rankNormalised([30, 10, 20, 20]), [1, 0, 0.5, 0.5])
        assertArray(Normalisation.rankNormalised([7, 7]), [0.5, 0.5])
        assertArray(Normalisation.quantileNormalisedToUniform([10, 30, 20]), [0, 1, 0.5])
        let normal = Normalisation.quantileNormalisedToNormal([10, 20, 30])
        XCTAssertEqual(normal[1], 0, accuracy: 1e-9)
        XCTAssertEqual(normal[0], -normal[2], accuracy: 1e-9)
        XCTAssertEqual(normal[2], 0.967421566101701, accuracy: 1e-8)
        assertArray(Normalisation.quantileNormalisedToNormal([7, 7]), [0, 0])
        XCTAssertTrue(Normalisation.rankNormalised([1, .nan]).allSatisfy(\.isNaN))
    }

    func test_vectorNormsSoftmaxMaxAbsDecimal() {
        assertArray(Normalisation.l1Normalised([3, -1]), [0.75, -0.25])
        assertArray(Normalisation.l2Normalised([3, 4]), [0.6, 0.8])
        assertArray(Normalisation.unitVector([3, 4]), [0.6, 0.8])
        assertArray(Normalisation.l1Normalised([0, 0]), [0, 0])
        assertArray(Normalisation.l2Normalised([1e308, 1e308]),
                    [1 / sqrt(2.0), 1 / sqrt(2.0)])
        let probabilities = Normalisation.softmax([1000, 1001, 1002])
        XCTAssertEqual(probabilities.reduce(0, +), 1, accuracy: accuracy)
        XCTAssertEqual(probabilities[2] / probabilities[1], exp(1.0), accuracy: 1e-12)
        assertArray(Normalisation.softmax([5, 5]), [0.5, 0.5])
        assertArray(Normalisation.logSoftmax([0, 0]), [-log(2.0), -log(2.0)])
        XCTAssertTrue(Normalisation.softmax([1, .infinity]).allSatisfy(\.isNaN))
        assertArray(Normalisation.maxAbsNormalised([-250, 50]), [-1, 0.2])
        assertArray(Normalisation.decimalScaled([-250, 50]), [-0.25, 0.05])
        assertArray(Normalisation.decimalScaled([0.05]), [0.5])
        assertArray(Normalisation.maxAbsNormalised([0, 0]), [0, 0])
    }

    func test_powerTransforms() {
        XCTAssertEqual(Normalisation.boxCox(number: 4, lambda: 0.5), 2, accuracy: accuracy)
        XCTAssertEqual(Normalisation.boxCox(number: exp(1.0), lambda: 0), 1, accuracy: accuracy)
        XCTAssertTrue(Normalisation.boxCox(number: 0, lambda: 1).isNaN)
        assertArray(Normalisation.boxCoxNormalised([1, 4, 9], lambda: 0.5), [0, 2, 4])
        XCTAssertTrue(Normalisation.boxCoxNormalised([1, -1], lambda: 1).allSatisfy(\.isNaN))
        XCTAssertEqual(Normalisation.yeoJohnson(number: 0, lambda: 0.5), 0, accuracy: accuracy)
        XCTAssertEqual(Normalisation.yeoJohnson(number: 3, lambda: 0), log(4.0), accuracy: accuracy)
        XCTAssertEqual(Normalisation.yeoJohnson(number: -3, lambda: 2), -log(4.0), accuracy: accuracy)
        XCTAssertEqual(Normalisation.yeoJohnson(number: -1, lambda: 1), -1, accuracy: accuracy)
        XCTAssertTrue(Normalisation.yeoJohnsonNormalised([1, .nan], lambda: 1).allSatisfy(\.isNaN))
    }

    func test_batchAndLayer() {
        let rows = [[1.0, 3.0], [3.0, 5.0]]
        let layer = Normalisation.layerNormalised(rows, epsilon: 0)
        assertArray(layer[0], [-1, 1]); assertArray(layer[1], [-1, 1])
        let batch = Normalisation.batchNormalised(rows, epsilon: 0)
        assertArray(batch[0], [-1, -1]); assertArray(batch[1], [1, 1])
        // Constant row/column maps to beta, not NaN.
        assertArray(Normalisation.layerNormalised([[7, 7]], beta: 2)[0], [2, 2])
        XCTAssertTrue(Normalisation.layerNormalised([[1], [1, 2]])[0][0].isNaN)
        XCTAssertTrue(Normalisation.batchNormalised([[1, .nan]])[0].allSatisfy(\.isNaN))
        XCTAssertEqual(Normalisation.layerNormalised([]), [])
    }

    func test_parallelVariantsMatchSerial() {
        let values = largeSample()
        XCTAssertEqual(Normalisation.parallelTanh(values), values.map { Normalisation.tanh(number: $0) })
        XCTAssertEqual(Normalisation.parallelSoftsign(values), values.map { Normalisation.softsign(number: $0) })
        XCTAssertEqual(Normalisation.parallelArctanNormalised(values),
                       values.map { Normalisation.arctanNormalised(number: $0) })
        XCTAssertEqual(Normalisation.parallelRobustNormalised(values), Normalisation.robustNormalised(values))
        XCTAssertEqual(Normalisation.parallelWinsorisedMinMaxNormalised(values),
                       Normalisation.winsorisedMinMaxNormalised(values))
        XCTAssertEqual(Normalisation.parallelMaxAbsNormalised(values), Normalisation.maxAbsNormalised(values))
        XCTAssertEqual(Normalisation.parallelDecimalScaled(values), Normalisation.decimalScaled(values))
        XCTAssertEqual(Normalisation.parallelBoxCoxNormalised(values, lambda: 0.5),
                       Normalisation.boxCoxNormalised(values, lambda: 0.5))
        XCTAssertEqual(Normalisation.parallelYeoJohnsonNormalised(values, lambda: 0.5),
                       Normalisation.yeoJohnsonNormalised(values, lambda: 0.5))
        for (parallel, serial) in [
            (Normalisation.parallelL1Normalised(values), Normalisation.l1Normalised(values)),
            (Normalisation.parallelL2Normalised(values), Normalisation.l2Normalised(values)),
            (Normalisation.parallelSoftmax(values), Normalisation.softmax(values)),
            (Normalisation.parallelLogSoftmax(values), Normalisation.logSoftmax(values)),
        ] {
            for (a, e) in zip(parallel, serial) { XCTAssertEqual(a, e, accuracy: 1e-12) }
        }
        XCTAssertEqual(Normalisation.parallelSoftmax(values).reduce(0, +), 1, accuracy: 1e-12)
        var poisoned = values; poisoned[poisoned.count - 1] = .nan
        XCTAssertTrue(Normalisation.parallelSoftmax(poisoned).allSatisfy(\.isNaN))
        XCTAssertTrue(Normalisation.parallelL2Normalised(poisoned).allSatisfy(\.isNaN))
        let rows = (0..<200).map { row in (0..<200).map { Double(row + $0) } }
        XCTAssertEqual(Normalisation.parallelLayerNormalised(rows), Normalisation.layerNormalised(rows))
    }
}

fileprivate extension String.StringInterpolation {

    mutating func appendInterpolation(max2Trailing number: Double) {
        // Truncate towards zero to two fraction digits, then format with a
        // fixed precision. NumberFormatter is not used here: its rounding
        // and fraction-digit handling differ between Darwin Foundation and
        // swift-corelibs-foundation on Linux, which made these snapshots
        // platform-dependent.
        let truncated = (number * 100).rounded(.towardZero) / 100
        self.appendLiteral(String(format: "%.2f", truncated))
    }
}
