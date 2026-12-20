/*:
 # Memory or processing?

 The caller chooses: allocating, in-place, parallel, streaming.
 See docs/BENCHMARKS.md for measured memory-vs-time numbers.
 */
import SwiftNormalisation

let data = (0..<100_000).map { Double($0 % 1000) }

// Allocating: input preserved, one new array.
let scaled = Normalisation.minMaxNormalised(data)

// In-place: zero extra allocation.
var copy = data
Normalisation.minMaxNormaliseInPlace(&copy, execution: .serial)
copy == scaled // true

// Parallel engages above 16 384 elements.
let parallel = Normalisation.parallelMinMaxNormalised(data)
parallel == scaled // true

// Streaming: constant memory, fit then transform chunk by chunk.
var stream = StreamingNormaliser()
stream.fit(data)
let chunk = stream.transformMinMax(Array(data.prefix(10)))
