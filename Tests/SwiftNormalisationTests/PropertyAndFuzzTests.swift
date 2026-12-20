
import XCTest
@testable import SwiftNormalisation

/// Deterministic property + fuzz tests: seeded, so failures reproduce.
final class PropertyAndFuzzTests: XCTestCase {
    struct RNG: RandomNumberGenerator {
        var state: UInt64
        mutating func next() -> UInt64 { state = state &* 6364136223846793005 &+ 1442695040888963407; return state >> 11 }
    }
    func samples(_ n: Int, seed: UInt64, scale: Double = 100) -> [Double] {
        var rng = RNG(state: seed)
        return (0..<n).map { _ in (Double(rng.next() % 200_001) / 1000 - 100) * scale / 100 }
    }
    func testMinMaxRangeAndMonotonicity() {
        for seed: UInt64 in [1, 42, 999] {
            let x = samples(500, seed: seed); let y = Normalisation.minMaxNormalised(x)
            XCTAssertEqual(y.count, x.count)
            XCTAssertTrue(y.allSatisfy { $0 >= -1e-12 && $0 <= 1 + 1e-12 })
            let pairs = zip(x, y).sorted { $0.0 < $1.0 }
            XCTAssertTrue(zip(pairs, pairs.dropFirst()).allSatisfy { $0.1 <= $1.1 + 1e-12 })
        }
    }
    func testZScoreMomentsAndSoftmaxSum() {
        let x = samples(1000, seed: 7); let z = Normalisation.zScoreNormalised(x)
        XCTAssertEqual(z.reduce(0,+)/Double(z.count), 0, accuracy: 1e-9)
        let s = Normalisation.softmax(x)
        XCTAssertEqual(s.reduce(0,+), 1, accuracy: 1e-9); XCTAssertTrue(s.allSatisfy { $0 >= 0 })
    }
    func testScaleInverseRoundTrip() {
        for v in samples(200, seed: 3) {
            let y = Normalisation.scale(number: v, minMeasure: -50, maxMeasure: 150, minScale: 0, maxScale: 1)
            let back = Normalisation.inverseScale(number: y, minMeasure: -50, maxMeasure: 150, minScale: 0, maxScale: 1)
            XCTAssertEqual(back, v, accuracy: 1e-9)
        }
    }
    func testParallelEqualsSerial() {
        let x = samples(50_000, seed: 11)
        XCTAssertEqual(Normalisation.parallelMinMaxNormalised(x), Normalisation.minMaxNormalised(x))
        XCTAssertEqual(Normalisation.parallelSigmoid(x), x.map { Normalisation.sigmoid(number: $0) })
    }
    /// Fuzz: extremes must never trap; results are finite or NaN per contract.
    func testFuzzExtremesNeverTrap() {
        let pool: [Double] = [0, -0, 1, -1, 1e308, -1e308, 1e-308, .infinity, -.infinity, .nan, 5e-324]
        var rng = RNG(state: 12345)
        for _ in 0..<300 {
            let x = (0..<Int(rng.next() % 20)).map { _ in pool[Int(rng.next() % UInt64(pool.count))] }
            _ = Normalisation.minMaxNormalised(x); _ = Normalisation.zScoreNormalised(x)
            _ = Normalisation.softmax(x); _ = Normalisation.robustNormalised(x)
            _ = Normalisation.l1Normalised(x); _ = Normalisation.l2Normalised(x)
            _ = Normalisation.rankNormalised(x); _ = Normalisation.winsorised(x)
            for v in x { _ = Normalisation.sigmoid(number: v); _ = Normalisation.zScore(number: v, mean: v, standardDeviation: abs(v)) }
        }
    }
    func testSendableTypesCrossTasks() async {
        let scaler = MinMaxScaler(fitting: [0, 10])!
        let out = await Task.detached { scaler.transform([5]) }.value
        XCTAssertEqual(out, [0.5])
    }
}
