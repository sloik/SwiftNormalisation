// Benchmark for the collection methods. Not part of the package; compile
// it together with the library source in release mode:
//
//   swiftc -O -o /tmp/normalisation-benchmark \
//       Sources/SwiftNormalisation/SwiftNormalisation.swift \
//       tools/benchmark/main.swift
//   /tmp/normalisation-benchmark
//
// Reports the best of several runs per size. Numbers depend on the
// machine, core count and memory bandwidth; compare methods within one
// run, not absolute values across machines.

import Foundation
import Dispatch

func sample(count: Int) -> [Double] {
    var seed: UInt64 = 88172645463325252
    return (0..<count).map { _ in
        seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17
        return Double(seed % 100000) / 100.0 - 500
    }
}

func bench(_ label: String, count: Int, _ body: () -> [Double]) {
    _ = body() // warm up
    var best = Double.infinity
    var checksum = 0.0
    let repetitions = count >= 10_000_000 ? 5 : (count >= 1_000_000 ? 9 : 21)
    for _ in 0..<repetitions {
        let start = DispatchTime.now().uptimeNanoseconds
        let result = body()
        let elapsed = Double(DispatchTime.now().uptimeNanoseconds - start) / 1e6
        checksum += result[result.count / 2]
        best = min(best, elapsed)
    }
    let rate = Double(count) / best / 1000
    print("\(label) n=\(count) best=\(String(format: "%8.3f", best)) ms"
        + "  \(String(format: "%6.0f", rate)) M elements/s  checksum=\(checksum)")
}

print("active processors: \(ProcessInfo.processInfo.activeProcessorCount)")
for count in [100_000, 1_000_000, 10_000_000] {
    let data = sample(count: count)
    bench("minMaxNormalised          ", count: count) { Normalisation.minMaxNormalised(data) }
    bench("parallelMinMaxNormalised  ", count: count) { Normalisation.parallelMinMaxNormalised(data) }
    bench("zScoreNormalised          ", count: count) { Normalisation.zScoreNormalised(data) }
    bench("parallelZScoreNormalised  ", count: count) { Normalisation.parallelZScoreNormalised(data) }
    bench("sigmoid (serial map)      ", count: count) { data.map { Normalisation.sigmoid(number: $0) } }
    bench("parallelSigmoid           ", count: count) { Normalisation.parallelSigmoid(data) }
    print()
}
