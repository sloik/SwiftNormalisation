// Benchmark for the collection methods. Not part of the package; compile
// it together with the library source in release mode:
//
//   swiftc -O -o /tmp/normalisation-benchmark \
//       Sources/SwiftNormalisation/*.swift \
//       tools/benchmark/main.swift
//   /tmp/normalisation-benchmark
//
// Reports the best of several runs per size. Numbers depend on the
// machine, core count and memory bandwidth; compare methods within one
// run, not absolute values across machines.

import Foundation
import Dispatch

/// Machine-readable rows for docs/BENCHMARKS.md and the chart
/// generator: run with `--json` to print only JSON.
struct Row { let label: String; let count: Int; let bestMs: Double
             let extraBytesPerElement: Double }
var rows: [Row] = []
let jsonMode = CommandLine.arguments.contains("--json")
func record(_ label: String, _ count: Int, _ best: Double, _ extra: Double) {
    rows.append(Row(label: label.trimmingCharacters(in: .whitespaces),
                    count: count, bestMs: best, extraBytesPerElement: extra))
}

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
    record(label, count, best, 8)
    if !jsonMode { print("\(label) n=\(count) best=\(String(format: "%8.3f", best)) ms"
        + "  \(String(format: "%6.0f", rate)) M elements/s  checksum=\(checksum)") }
}


/// In-place rows: the buffer is reset outside the timed region, so
/// only the transform itself is measured (no output allocation).
func benchInPlace(_ label: String, count: Int, data: [Double],
                  _ body: (inout [Double]) -> Void) {
    var warm = data
    if !warm.isEmpty { warm[0] = data[0] } // force a unique buffer (no COW in timing)
    body(&warm)
    var best = Double.infinity
    var checksum = 0.0
    let repetitions = count >= 10_000_000 ? 5 : (count >= 1_000_000 ? 9 : 21)
    for _ in 0..<repetitions {
        var values = data
        if !values.isEmpty { values[0] = data[0] } // unique buffer, outside timing
        let start = DispatchTime.now().uptimeNanoseconds
        body(&values)
        let elapsed = Double(DispatchTime.now().uptimeNanoseconds - start) / 1e6
        checksum += values[values.count / 2]
        best = min(best, elapsed)
    }
    let rate = Double(count) / best / 1000
    record(label, count, best, 0)
    if !jsonMode { print("\(label) n=\(count) best=\(String(format: "%8.3f", best)) ms"
        + "  \(String(format: "%6.0f", rate)) M elements/s  checksum=\(checksum)") }
}

/// Native-Float rows (4 bytes/element, computed in Float).
func benchFloat(_ label: String, count: Int, _ body: () -> [Float]) {
    _ = body()
    var best = Double.infinity
    var checksum = 0.0
    let repetitions = count >= 10_000_000 ? 5 : (count >= 1_000_000 ? 9 : 21)
    for _ in 0..<repetitions {
        let start = DispatchTime.now().uptimeNanoseconds
        let result = body()
        let elapsed = Double(DispatchTime.now().uptimeNanoseconds - start) / 1e6
        checksum += Double(result[result.count / 2])
        best = min(best, elapsed)
    }
    let rate = Double(count) / best / 1000
    record(label, count, best, 4)
    if !jsonMode { print("\(label) n=\(count) best=\(String(format: "%8.3f", best)) ms"
        + "  \(String(format: "%6.0f", rate)) M elements/s  checksum=\(checksum)") }
}

/// Streaming row: fit once (outside timing), then transform chunk by chunk through a
/// reusable buffer — working memory is one chunk, however large n is.
func benchStreaming(_ label: String, count: Int, data: [Double]) {
    var normaliser = StreamingNormaliser()
    Normalisation.forEachChunk(data, chunkSize: 65_536) { normaliser.fit(chunk: $0) }
    var transformer = ChunkedTransformer(chunkSize: 65_536)!
    func run() -> Double {
        var checksum = 0.0
        Normalisation.forEachChunk(data, chunkSize: 65_536) { chunk in
            let transformed = transformer.process(chunk: chunk) { buffer in
                normaliser.transformMinMaxInPlace(&buffer)
            }
            checksum += transformed[transformed.startIndex]
        }
        return checksum
    }
    _ = run()
    var best = Double.infinity
    var checksum = 0.0
    let repetitions = count >= 10_000_000 ? 5 : (count >= 1_000_000 ? 9 : 21)
    for _ in 0..<repetitions {
        let start = DispatchTime.now().uptimeNanoseconds
        checksum += run()
        let elapsed = Double(DispatchTime.now().uptimeNanoseconds - start) / 1e6
        best = min(best, elapsed)
    }
    let rate = Double(count) / best / 1000
    record(label, count, best, 65_536.0 * 8 / Double(count))
    if !jsonMode { print("\(label) n=\(count) best=\(String(format: "%8.3f", best)) ms"
        + "  \(String(format: "%6.0f", rate)) M elements/s  checksum=\(checksum)") }
}

if !jsonMode { print("active processors: \(ProcessInfo.processInfo.activeProcessorCount)") }
for count in [1_000, 10_000, 100_000, 1_000_000, 10_000_000] {
    let data = sample(count: count)
    bench("minMaxNormalised          ", count: count) { Normalisation.minMaxNormalised(data) }
    bench("parallelMinMaxNormalised  ", count: count) { Normalisation.parallelMinMaxNormalised(data) }
    bench("zScoreNormalised          ", count: count) { Normalisation.zScoreNormalised(data) }
    bench("parallelZScoreNormalised  ", count: count) { Normalisation.parallelZScoreNormalised(data) }
    bench("sigmoid (serial map)      ", count: count) { data.map { Normalisation.sigmoid(number: $0) } }
    bench("parallelSigmoid           ", count: count) { Normalisation.parallelSigmoid(data) }
    // Memory-aware rows: in-place (zero extra), streaming/chunked
    // (constant working memory), fused vs staged, native Float.
    benchInPlace("minMax in-place serial    ", count: count, data: data) {
        Normalisation.minMaxNormaliseInPlace(&$0, execution: .serial)
    }
    benchInPlace("minMax in-place parallel  ", count: count, data: data) {
        Normalisation.minMaxNormaliseInPlace(&$0, execution: .parallel())
    }
    benchInPlace("zScore in-place serial    ", count: count, data: data) {
        Normalisation.zScoreNormaliseInPlace(&$0, execution: .serial)
    }
    benchInPlace("zScore in-place parallel  ", count: count, data: data) {
        Normalisation.zScoreNormaliseInPlace(&$0, execution: .parallel())
    }
    bench("minMax streaming 64k      ", count: count) {
        Normalisation.minMaxNormalised(data, memory: .streaming(chunkSize: 65_536))
    }
    benchStreaming("streaming transform chunks", count: count, data: data)
    bench("staged sigmoid(zScore)    ", count: count) {
        Normalisation.zScoreNormalised(data).map { Normalisation.sigmoid(number: $0) }
    }
    bench("fusedZScoreSigmoid        ", count: count) {
        Normalisation.fusedZScoreSigmoid(data)
    }
    benchInPlace("fusedZScoreSigmoid in-pl. ", count: count, data: data) {
        Normalisation.fusedZScoreSigmoidInPlace(&$0)
    }
    let dataFloat = data.map(Float.init)
    benchFloat("minMax Float-native       ", count: count) {
        Normalisation.minMaxNormalisedFloatNative(dataFloat)
    }
    benchFloat("sigmoid Float-native      ", count: count) {
        Normalisation.sigmoidFloatNative(dataFloat)
    }
    // Sorting / statistics-heavy families for the comparison tables.
    bench("robustNormalised          ", count: count) { Normalisation.robustNormalised(data) }
    bench("rankNormalised            ", count: count) { Normalisation.rankNormalised(data) }
    bench("softmax                   ", count: count) { Normalisation.softmax(data) }
    bench("layerNormalised           ", count: count) { Normalisation.layerNormalised([data])[0] }
    if !jsonMode { print() }
}
if jsonMode {
    let items = rows.map { r in
        "{\"label\": \"\(r.label)\", \"count\": \(r.count), "
        + "\"bestMs\": \(r.bestMs), \"extraBytesPerElement\": \(r.extraBytesPerElement)}"
    }
    print("{\"activeProcessors\": \(ProcessInfo.processInfo.activeProcessorCount), \"rows\": [")
    print(items.joined(separator: ",\n"))
    print("]}")
}
