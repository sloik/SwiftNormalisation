import XCTest
@testable import SwiftNormalisation

final class ConfigurationTests: XCTestCase {
    private func assertClose(_ a: [Double], _ b: [Double], accuracy: Double = 1e-12,
                             file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(a.count, b.count, file: file, line: line)
        for (x, y) in zip(a, b) {
            if y.isNaN { XCTAssertTrue(x.isNaN, file: file, line: line) }
            else { XCTAssertEqual(x, y, accuracy: accuracy, file: file, line: line) }
        }
    }

    func testParameterisedSigmoidAndSoftmaxTemperature() {
        XCTAssertEqual(Normalisation.sigmoid(number: 5, steepness: 3, center: 5), 0.5)
        XCTAssertGreaterThan(Normalisation.sigmoid(number: 6, steepness: 3, center: 5),
                             Normalisation.sigmoid(number: 6, steepness: 1, center: 5))
        XCTAssertLessThan(Normalisation.sigmoid(number: 6, steepness: -1, center: 5), 0.5)
        XCTAssertTrue(Normalisation.sigmoid(number: 0, steepness: .nan).isNaN)
        XCTAssertEqual(Normalisation.logistic(number: 0), 0.5)
        let sharp = Normalisation.softmax([1, 2, 3], temperature: 0.5)
        let flat = Normalisation.softmax([1, 2, 3], temperature: 2)
        XCTAssertGreaterThan(sharp[2], flat[2])
        XCTAssertEqual(sharp.reduce(0, +), 1, accuracy: 1e-12)
        assertClose(Normalisation.softmax([1, 2], temperature: 0), [.nan, .nan])
        assertClose(Normalisation.logSoftmax([1, 2, 3], temperature: 1).map(exp),
                    Normalisation.softmax([1, 2, 3]), accuracy: 1e-12)
        XCTAssertEqual(Normalisation.signedPower(number: -9, exponent: 0.5), -3)
        XCTAssertTrue(Normalisation.signedPower(number: 9, exponent: 0).isNaN)
    }

    func testStatisticsHelpers() {
        XCTAssertEqual(Normalisation.mean([1, 2, 3, 4]), 2.5)
        XCTAssertEqual(Normalisation.median([1, 2, 3, 4]), 2.5)
        XCTAssertEqual(Normalisation.variance([2, 4, 4, 4, 5, 5, 7, 9]), 4)
        XCTAssertEqual(Normalisation.variance([1, 2, 3], dispersion: .sample), 1)
        XCTAssertTrue(Normalisation.variance([1], dispersion: .sample).isNaN)
        XCTAssertEqual(Normalisation.standardDeviation([2, 4, 4, 4, 5, 5, 7, 9]), 2)
        XCTAssertEqual(Normalisation.interquartileRange([1, 2, 3, 4, 5]), 2)
        XCTAssertEqual(Normalisation.medianAbsoluteDeviation([1, 1, 2, 2, 4, 6, 9]), 1)
        XCTAssertEqual(Normalisation.trimmedMean([1, 2, 3, 4, 100], trimmingProportion: 0.2), 3)
        XCTAssertTrue(Normalisation.trimmedMean([1], trimmingProportion: 0.5).isNaN)
        XCTAssertEqual(Normalisation.midrange([10, 20, 60]), 35)
        XCTAssertTrue(Normalisation.mean([]).isNaN)
        XCTAssertTrue(Normalisation.mean([1, .infinity]).isNaN)
    }

    func testConfiguredCollections() {
        let values = [2.0, 4, 4, 4, 5, 5, 7, 9]
        let sample = Normalisation.zScoreNormalised(values, dispersion: .sample)
        XCTAssertEqual(Normalisation.standardDeviation(sample, dispersion: .sample), 1, accuracy: 1e-12)
        assertClose(Normalisation.robustNormalised([1, 2, 3, 4, 5],
                                                   lowerQuantile: 0.25, upperQuantile: 0.75),
                    Normalisation.robustNormalised([1, 2, 3, 4, 5]))
        assertClose(Normalisation.robustNormalised([1, 2], lowerQuantile: 0.9, upperQuantile: 0.1),
                    [.nan, .nan])
        // median 2, MAD 1 -> scale 1.4826
        let mad = Normalisation.madNormalised([1, 1, 2, 2, 4, 6, 9])
        XCTAssertEqual(mad[6], 7 / 1.4826, accuracy: 1e-12)
        assertClose(Normalisation.madNormalised([5, 5, 5]), [.nan, .nan, .nan])
    }

    func testNaNPolicies() {
        let values = [0.0, 5, .nan, 10]
        assertClose(Normalisation.minMaxNormalised(values, nanPolicy: .propagate),
                    [.nan, .nan, .nan, .nan])
        assertClose(Normalisation.minMaxNormalised(values, nanPolicy: .ignore),
                    [0, 0.5, .nan, 1])
        assertClose(Normalisation.minMaxNormalised(values, nanPolicy: .imputeMean),
                    [0, 0.5, 0.5, 1])
        assertClose(Normalisation.minMaxNormalised(values, nanPolicy: .imputeMedian),
                    [0, 0.5, 0.5, 1])
        assertClose(Normalisation.imputed([1, .nan, 3], policy: .imputeMean), [1, 2, 3])
        assertClose(Normalisation.zScoreNormalised([1, .nan, 3], nanPolicy: .ignore),
                    [-1, .nan, 1])
        assertClose(Normalisation.minMaxNormalised([1, .infinity], nanPolicy: .ignore),
                    [.nan, .nan])
        assertClose(Normalisation.robustNormalised([1, 2, .nan, 4, 5], nanPolicy: .ignore),
                    Normalisation.robustNormalised([1, 2, 4, 5]).enumerated().map {
                        $0.offset < 2 ? $0.element : $0.element
                    }.insertingNaN(at: 2))
    }

    func testMoreNormalisations() {
        assertClose(Normalisation.lpNormalised([3, 4], p: 1), Normalisation.l1Normalised([3, 4]))
        assertClose(Normalisation.lpNormalised([3, 4], p: 2), [0.6, 0.8])
        assertClose(Normalisation.lpNormalised([3, -4], p: .infinity), [0.75, -1])
        assertClose(Normalisation.lpNormalised([1], p: 0), [.nan])
        assertClose(Normalisation.rmsNormalised([3, 4]), [3 / (12.5).squareRoot(), 4 / (12.5).squareRoot()])
        assertClose(Normalisation.meanCentred([1, 2, 3]), [-1, 0, 1])
        let pareto = Normalisation.paretoScaled([2, 4, 4, 4, 5, 5, 7, 9]) // mean 5 sd 2
        XCTAssertEqual(pareto[7], 4 / 2.0.squareRoot(), accuracy: 1e-12)
        let vast = Normalisation.vastScaled([2, 4, 4, 4, 5, 5, 7, 9])
        XCTAssertEqual(vast[7], 4 * 5 / 4, accuracy: 1e-12)
        assertClose(Normalisation.rangeScaled([10, 20, 30]), [0.5, 1, 1.5])
        assertClose(Normalisation.rangeScaled([5, 5]), [.nan, .nan])
    }

    func testAutomaticLambda() {
        // Squares of a spread-out sample: lambda near 0.5 undoes the square.
        let roots = (1...40).map { Double($0) }
        let squared = roots.map { $0 * $0 }
        let lambda = Normalisation.estimatedBoxCoxLambda(squared)
        XCTAssertEqual(lambda, 0.5, accuracy: 0.15)
        let auto = Normalisation.boxCoxAutoNormalised(squared)
        XCTAssertEqual(auto.lambda, lambda, accuracy: 1e-9)
        XCTAssertTrue(Normalisation.estimatedBoxCoxLambda([1, -2]).isNaN)
        let shifted = roots.map { $0 * $0 - 100 }
        let yj = Normalisation.yeoJohnsonAutoNormalised(shifted)
        XCTAssertTrue(yj.lambda.isFinite)
        XCTAssertTrue(yj.values.allSatisfy(\.isFinite))
    }

    func testInverses() {
        let scaled = Normalisation.scale(number: 90, minMeasure: 80, maxMeasure: 100,
                                         minScale: 0, maxScale: 100)
        XCTAssertEqual(Normalisation.inverseScale(number: scaled, minMeasure: 80,
                                                  maxMeasure: 100, minScale: 0, maxScale: 100), 90)
        XCTAssertEqual(Normalisation.inverseZScore(number: 2, mean: 170, standardDeviation: 7), 184)
        XCTAssertEqual(Normalisation.logit(probability: Normalisation.sigmoid(number: 1.5)),
                       1.5, accuracy: 1e-12)
        XCTAssertEqual(Normalisation.logit(probability: 0), -.infinity)
        XCTAssertTrue(Normalisation.logit(probability: 1.5).isNaN)
        for lambda in [-1.0, 0, 0.5, 2] {
            let y = Normalisation.boxCox(number: 9, lambda: lambda)
            XCTAssertEqual(Normalisation.inverseBoxCox(number: y, lambda: lambda), 9, accuracy: 1e-9)
            for x in [-3.0, 0, 4] {
                let t = Normalisation.yeoJohnson(number: x, lambda: lambda)
                XCTAssertEqual(Normalisation.inverseYeoJohnson(number: t, lambda: lambda), x,
                               accuracy: 1e-9)
            }
        }
        XCTAssertEqual(Normalisation.inverseSoftsign(number: Normalisation.softsign(number: 3)),
                       3, accuracy: 1e-12)
        XCTAssertEqual(Normalisation.inverseTanh(number: Normalisation.tanh(number: 0.7)),
                       0.7, accuracy: 1e-12)
    }

    func testGroupsAndMatrices() {
        assertClose(Normalisation.minMaxNormalisedByGroup([0, 10, 100, 200], by: ["a", "a", "b", "b"]),
                    [0, 1, 0, 1])
        assertClose(Normalisation.zScoreNormalisedByGroup([1, 3, 10, 20], by: [1, 1, 2, 2]),
                    [-1, 1, -1, 1])
        assertClose(Normalisation.minMaxNormalisedByGroup([1, 2], by: ["only"]),
                    [.nan, .nan])
        let rows = [[0.0, 10], [5, 20], [10, 30]]
        XCTAssertEqual(Normalisation.minMaxNormalisedColumns(rows),
                       [[0, 0], [0.5, 0.5], [1, 1]])
        XCTAssertEqual(Normalisation.zScoreNormalisedColumns([[1, 10], [3, 20]]),
                       [[-1, -1], [1, 1]])
        XCTAssertEqual(Normalisation.normaliseRows(rows, using: Normalisation.minMaxNormalised),
                       [[0, 1], [0, 1], [0, 1]])
        let ragged = Normalisation.normaliseColumns([[1, 2], [3]], using: Normalisation.minMaxNormalised)
        XCTAssertTrue(ragged.flatMap { $0 }.allSatisfy(\.isNaN))
    }

    func testFittedScalers() {
        let minMax = MinMaxScaler(fitting: [80, 100])!
        XCTAssertEqual(minMax.transform(90), 0.5)
        XCTAssertEqual(minMax.transform(110), 1.5) // extrapolates, like scale
        XCTAssertEqual(minMax.inverseTransform(0.5), 90)
        XCTAssertNil(MinMaxScaler(fitting: [5, 5]))
        XCTAssertNil(MinMaxScaler(fitting: []))
        let standard = StandardScaler(fitting: [2, 4, 4, 4, 5, 5, 7, 9])!
        XCTAssertEqual(standard.transform(9), 2)
        XCTAssertEqual(standard.inverseTransform(standard.transform([1, 2])), [1, 2])
        let robust = RobustScaler(fitting: [1, 2, 3, 4, 5])!
        XCTAssertEqual(robust.transform(5), 1)
        XCTAssertEqual(robust.inverseTransform(1), 5)
        let maxAbs = MaxAbsScaler(fitting: [-250, 50])!
        XCTAssertEqual(maxAbs.transform(-250), -1)
        XCTAssertEqual(MaxAbsScaler(fitting: [0, 0])!.transform(0), 0)
        XCTAssertNil(StandardScaler(fitting: [1, .nan]))
    }

    func testStreaming() {
        var stats = OnlineStatistics()
        stats.update([2, 4, 4, 4, 5, 5, 7, 9, .nan])
        XCTAssertEqual(stats.count, 8)
        XCTAssertEqual(stats.ignoredCount, 1)
        XCTAssertEqual(stats.mean, 5, accuracy: 1e-12)
        XCTAssertEqual(stats.standardDeviation, 2, accuracy: 1e-12)
        XCTAssertEqual(stats.minimum, 2)
        XCTAssertEqual(stats.maximum, 9)
        XCTAssertEqual(stats.zScore(9), 2, accuracy: 1e-12)
        var left = OnlineStatistics(); left.update([1, 2, 3])
        var right = OnlineStatistics(); right.update([4, 5, 6, 7])
        let merged = left.merged(with: right)
        XCTAssertEqual(merged.count, 7)
        XCTAssertEqual(merged.mean, 4, accuracy: 1e-12)
        XCTAssertEqual(merged.variance, Normalisation.variance([1, 2, 3, 4, 5, 6, 7]),
                       accuracy: 1e-12)

        var ema = ExponentialMovingAverage(alpha: 0.5)!
        XCTAssertEqual(ema.update(10), 10)
        XCTAssertEqual(ema.update(20), 15)
        XCTAssertEqual(ema.update(.nan), 15)
        XCTAssertNil(ExponentialMovingAverage(alpha: 0))
        XCTAssertNil(ExponentialMovingAverage(alpha: 1.5))

        var median = StreamingQuantile(probability: 0.5)!
        for value in 1...1001 { median.update(Double(value)) }
        XCTAssertEqual(median.estimate, 501, accuracy: 5)
        var small = StreamingQuantile(probability: 0.5)!
        small.update(3); small.update(1)
        XCTAssertEqual(small.estimate, 2)
        XCTAssertNil(StreamingQuantile(probability: 1))
    }

    func testInPlaceExecutionFloatSIMD() {
        var values = [10.0, 20, 30, 60]
        Normalisation.minMaxNormaliseInPlace(&values)
        assertClose(values, [0, 0.2, 0.4, 1])
        var scores = [1.0, 2, 3]
        Normalisation.softmaxInPlace(&scores)
        XCTAssertEqual(scores.reduce(0, +), 1, accuracy: 1e-12)
        var squashed = [0.0, 2]
        Normalisation.sigmoidInPlace(&squashed)
        XCTAssertEqual(squashed[0], 0.5)

        let big = (0..<20_000).map { Double($0 % 977) }
        assertClose(Normalisation.sigmoid(big, execution: .parallel(workers: 2, threshold: 100)),
                    big.map { Normalisation.sigmoid(number: $0) })
        assertClose(Normalisation.minMaxNormalised(big, execution: .parallel(workers: 2, threshold: 100)),
                    Normalisation.minMaxNormalised(big))
        assertClose(Normalisation.zScoreNormalised([1, 2, 3], execution: .serial),
                    Normalisation.zScoreNormalised([1, 2, 3]))
        assertClose(Normalisation.map([1, 2], execution: .serial) { $0 * 2 }, [2, 4])

        XCTAssertEqual(Normalisation.scaleFloat(number: Float(90), minMeasure: 80, maxMeasure: 100,
                                           minScale: 0, maxScale: 100), 50)
        XCTAssertEqual(Normalisation.sigmoidFloat(number: Float(0)), 0.5)
        XCTAssertEqual(Normalisation.minMaxNormalisedFloat([Float(10), 20, 30]), [0, 0.5, 1])
        XCTAssertEqual(Normalisation.softmaxFloat([Float(1), 1]), [0.5, 0.5])
        XCTAssertEqual(Normalisation.zScoreNormalisedFloat([Float(1), 3]), [-1, 1])

        let lanes = Normalisation.scale(SIMD4<Double>(80, 90, 100, 110),
                                        minMeasure: 80, maxMeasure: 100,
                                        minScale: 0, maxScale: 100)
        XCTAssertEqual(lanes, SIMD4<Double>(0, 50, 100, 150))
        XCTAssertEqual(Normalisation.sigmoid(SIMD4<Double>(0, 0, 0, 0)).x, 0.5)
    }
}

private extension Array where Element == Double {
    func insertingNaN(at index: Int) -> [Double] {
        var copy = self
        copy.insert(.nan, at: index)
        return copy
    }
}
