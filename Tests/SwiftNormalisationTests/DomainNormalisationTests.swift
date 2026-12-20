import XCTest
@testable import SwiftNormalisation

final class DomainNormalisationTests: XCTestCase {
    private func assertClose(_ a: [Double], _ b: [Double], accuracy: Double = 1e-12,
                             file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(a.count, b.count, file: file, line: line)
        for (x, y) in zip(a, b) {
            if y.isNaN { XCTAssertTrue(x.isNaN, file: file, line: line) }
            else { XCTAssertEqual(x, y, accuracy: accuracy, file: file, line: line) }
        }
    }

    func testPiecewiseAndShapedScales() {
        let stops: [(input: Double, output: Double)] = [(0, 0), (10, 100), (20, 120)]
        XCTAssertEqual(Normalisation.piecewiseLinearScale(number: 5, stops: stops), 50)
        XCTAssertEqual(Normalisation.piecewiseLinearScale(number: 15, stops: stops), 110)
        XCTAssertEqual(Normalisation.piecewiseLinearScale(number: 30, stops: stops), 140)
        XCTAssertEqual(Normalisation.piecewiseLinearScale(number: 30, stops: stops, clamped: true), 120)
        XCTAssertTrue(Normalisation.piecewiseLinearScale(number: 1, stops: [(0, 0)]).isNaN)
        XCTAssertTrue(Normalisation.piecewiseLinearScale(
            number: 1, stops: [(0, 0), (0, 1)]).isNaN)
        XCTAssertEqual(Normalisation.smoothstep(number: 0, from: 0, to: 10), 0)
        XCTAssertEqual(Normalisation.smoothstep(number: 5, from: 0, to: 10), 0.5)
        XCTAssertEqual(Normalisation.smoothstep(number: 99, from: 0, to: 10), 1)
        XCTAssertEqual(Normalisation.smootherstep(number: 2.5, from: 0, to: 10), 0.103515625)
        XCTAssertTrue(Normalisation.smoothstep(number: 1, from: 5, to: 5).isNaN)
        XCTAssertEqual(Normalisation.gammaScale(number: 5, from: 0, to: 10, gamma: 2), 0.25)
        XCTAssertEqual(Normalisation.gammaScale(number: 5, from: 0, to: 10, gamma: 0.5),
                       0.5.squareRoot(), accuracy: 1e-12)
        XCTAssertTrue(Normalisation.gammaScale(number: 5, from: 0, to: 10, gamma: 0).isNaN)
        XCTAssertEqual(Normalisation.scaleToMinus1To1(number: 15, from: 10, to: 20), 0)
    }

    func testCyclicQuantities() {
        XCTAssertEqual(Normalisation.normalisedAngleDegrees(370), 10)
        XCTAssertEqual(Normalisation.normalisedAngleDegrees(-10), 350)
        XCTAssertEqual(Normalisation.signedAngleDegrees(270), -90)
        XCTAssertEqual(Normalisation.signedAngleDegrees(-270), 90)
        XCTAssertEqual(Normalisation.normalisedAngleRadians(3 * .pi), .pi, accuracy: 1e-12)
        XCTAssertEqual(Normalisation.cyclicDifference(from: 350, to: 10, period: 360), 20)
        XCTAssertEqual(Normalisation.cyclicDifference(from: 10, to: 350, period: 360), -20)
        XCTAssertTrue(Normalisation.wrapped(number: 1, period: 0).isNaN)
        XCTAssertTrue(Normalisation.wrapped(number: .infinity, period: 360).isNaN)
    }

    func testDistributionFunctions() {
        XCTAssertEqual(Normalisation.normalCDF(number: 0), 0.5, accuracy: 1e-12)
        XCTAssertEqual(Normalisation.normalCDF(number: 1.959963984540054), 0.975, accuracy: 1e-9)
        XCTAssertEqual(Normalisation.normalCDF(number: .infinity), 1)
        XCTAssertTrue(Normalisation.normalCDF(number: 0, standardDeviation: 0).isNaN)
        XCTAssertEqual(Normalisation.probit(probability: 0.975), 1.959963984540054, accuracy: 1e-7)
        XCTAssertEqual(Normalisation.probit(probability: 0.5), 0, accuracy: 1e-9)
        XCTAssertTrue(Normalisation.probit(probability: 1).isNaN)
        XCTAssertEqual(Normalisation.empiricalCDF([1, 2, 3, 4], at: 2.5), 0.5)
        XCTAssertTrue(Normalisation.empiricalCDF([], at: 1).isNaN)
        assertClose(Normalisation.quantileMapped([10, 20, 30], toReference: [0, 100]),
                    [100.0 / 6, 50, 500.0 / 6], accuracy: 1e-9)
        assertClose(Normalisation.quantileMapped([1, 1], toReference: [0, 10]), [5, 5])
        assertClose(Normalisation.histogramEqualised([10, 20, 30], levels: 256),
                    [0, 127.5, 255])
        assertClose(Normalisation.histogramEqualised([1, 2], levels: 1), [.nan, .nan])
        assertClose(Normalisation.contrastStretched([0, 50, 100],
                                                    lowerQuantile: 0, upperQuantile: 1),
                    [0, 0.5, 1])
    }

    func testSignedWeightsAndSignal() {
        XCTAssertEqual(Normalisation.signedLog1p(number: -9), -log(10.0), accuracy: 1e-12)
        XCTAssertEqual(Normalisation.signedSquareRoot(number: -9), -3)
        assertClose(Normalisation.probabilityNormalised([1, 3]), [0.25, 0.75])
        assertClose(Normalisation.probabilityNormalised([0, 0]), [.nan, .nan])
        assertClose(Normalisation.probabilityNormalised([1, -1]), [.nan, .nan])
        assertClose(Normalisation.sparsemax([2, 0, 0]), [1, 0, 0])
        assertClose(Normalisation.sparsemax([1, 1, 1]), [1.0 / 3, 1.0 / 3, 1.0 / 3])
        XCTAssertEqual(Normalisation.sparsemax([0.2, 1, -1]).reduce(0, +), 1, accuracy: 1e-12)
        assertClose(Normalisation.clippedZScoreNormalised([0, 0, 0, 10], limit: 1),
                    [-1, -1, -1, 1].map { $0 == -1 ? -0.5773502691896258 : 1 },
                    accuracy: 1e-9)
        assertClose(Normalisation.peakNormalised([-2, 1], targetPeak: 0.5), [-0.5, 0.25])
        assertClose(Normalisation.peakNormalised([0, 0]), [0, 0])
        let rms = Normalisation.rmsNormalised([3, 4], targetRMS: 1)
        XCTAssertEqual((rms.map { $0 * $0 }.reduce(0, +) / 2).squareRoot(), 1, accuracy: 1e-12)
        assertClose(Normalisation.indexed([50, 75, 25]), [100, 150, 50])
        assertClose(Normalisation.indexed([0, 1]), [.nan, .nan])
    }

    func testMLNormsAndQuantileScaler() {
        assertClose(Normalisation.rmsNormalisedRows([[3, 4]], epsilon: 0)[0],
                    [3 / (12.5).squareRoot(), 4 / (12.5).squareRoot()])
        XCTAssertEqual(Normalisation.instanceNormalised([[1, 3]], epsilon: 0),
                       Normalisation.layerNormalised([[1, 3]], epsilon: 0))
        assertClose(Normalisation.groupNormalised([[1, 3, 10, 20]], groups: 2, epsilon: 0)[0],
                    [-1, 1, -1, 1])
        XCTAssertTrue(Normalisation.groupNormalised([[1, 2, 3]], groups: 2)[0][0].isNaN)

        let scaler = QuantileScaler(fitting: [10, 20, 30, 40])!
        XCTAssertEqual(scaler.transform(10), 0.125)
        XCTAssertEqual(scaler.transform(25), 0.5)
        XCTAssertEqual(scaler.transform(999), 0.875)
        XCTAssertEqual(scaler.transformToNormal(25), 0, accuracy: 1e-9)
        XCTAssertEqual(scaler.inverseTransform(0.5), 25)
        XCTAssertTrue(scaler.inverseTransform(2).isNaN)
        XCTAssertNil(QuantileScaler(fitting: []))
        XCTAssertNil(QuantileScaler(fitting: [1, .nan]))
    }
}
