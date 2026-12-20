# Benchmarks: memory, time and speed

Every number on this page was measured, not estimated. The raw rows live in [`benchmarks/results.json`](benchmarks/results.json); the charts and tables are generated from that file by `tools/generate_benchmark_charts.py` and `tools/generate_benchmark_docs.py`, so they cannot drift from the measurements. Reproduce with:

```sh
swiftc -O -o /tmp/norm-bench Sources/SwiftNormalisation/*.swift \
    tools/benchmark/main.swift
/tmp/norm-bench --json > docs/benchmarks/results.json
python3 tools/generate_benchmark_charts.py
python3 tools/generate_benchmark_docs.py
```

**Environment of the committed run:** 2026-12-20, Ubuntu 24.04 x86_64 (VM), Swift 6.2, `swiftc -O`, 4 active processors. Best of 21 runs (9 at 1M, 5 at 10M) after a warm-up; deterministic pseudo-random input in [-500, 500]. In-place rows reset the buffer outside the timed region, so they measure the transform, not the copy. Compare methods *within* this run; absolute values move with hardware, core count and memory bandwidth.

## The trade-off in one picture

![Extra memory vs time at 10M elements](assets/bench-memory-vs-time.svg)

Left is less extra memory, down is faster. The bottom-left corner is the goal: in-place parallel variants use **zero** extra bytes per element *and* are the fastest linear methods, because they neither allocate nor write a second 80 MB array. Allocating serial variants pay for the output array twice: once to allocate and zero it, once in memory bandwidth. Streaming sits at almost zero extra memory with mid-pack time — its cost is the chunk machinery, its win is that the working set never grows.

## Time vs size

![Time vs collection size](assets/bench-time-vs-size.svg)

Log-log: a straight line is linear time. Note the kink between 1M and 10M for the allocating variants — 1M `Double`s (8 MB) still fit in cache, 10M (80 MB in, 80 MB out) are bounded by RAM bandwidth. That kink is exactly where the memory strategy starts to matter more than the arithmetic.

## Speedups

![Speedup vs collection size](assets/bench-speedup.svg)

At 10M elements: parallel min-max is 3.7x the serial allocating version; in-place parallel is 8.8x; fused z-score+sigmoid beats the staged pipeline 1.15x allocating and 1.47x in place. Below ~100k elements everything is sub-millisecond and thread dispatch is not free — the `Execution.parallel` threshold (16 384) exists so small inputs stay serial automatically.

## What each method costs

![Method cost at 1M elements](assets/bench-method-cost.svg)

Three cost classes: **linear scans** (min-max, z-score, layer, L1/L2 — a few passes, bandwidth-bound), **transcendental** (sigmoid, softmax, tanh — `exp` per element dominates; parallel helps almost linearly because the work is compute, not bandwidth), and **sorting** (robust, rank, quantile — O(n log n) with a sorted copy; two orders of magnitude above the linear scans at 10M). If you need robust statistics on huge data repeatedly, fit a `RobustScaler` once instead of re-sorting.

## Full tables (milliseconds, best of runs)

| Method | Extra B/elem | 1k | 10k | 100k | 1M | 10M |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `minMaxNormalised` | 8 | 0.002 | 0.018 | 0.183 | 1.98 | 65.51 |
| `parallelMinMaxNormalised` | 8 | 0.002 | 0.018 | 0.080 | 0.549 | 17.65 |
| `zScoreNormalised` | 8 | 0.002 | 0.017 | 0.170 | 1.84 | 63.91 |
| `parallelZScoreNormalised` | 8 | 0.002 | 0.017 | 0.076 | 0.533 | 16.94 |
| `sigmoid (serial map)` | 8 | 0.012 | 0.186 | 1.93 | 19.43 | 236 |
| `parallelSigmoid` | 8 | 0.007 | 0.082 | 0.403 | 4.39 | 109 |
| `minMax in-place serial` | 0 | 0.002 | 0.013 | 0.124 | 1.26 | 13.48 |
| `minMax in-place parallel` | 0 | 0.002 | 0.013 | 0.100 | 0.638 | 7.44 |
| `zScore in-place serial` | 0 | 0.001 | 0.008 | 0.079 | 0.787 | 8.26 |
| `zScore in-place parallel` | 0 | 0.001 | 0.008 | 0.116 | 0.442 | 5.28 |
| `minMax streaming 64k` | 8 | 0.002 | 0.013 | 0.132 | 1.34 | 59.65 |
| `streaming transform chunks` | 0.0524288 | 0.002 | 0.014 | 0.144 | 1.50 | 17.71 |
| `staged sigmoid(zScore)` | 8 | 0.014 | 0.198 | 2.73 | 28.98 | 305 |
| `fusedZScoreSigmoid` | 8 | 0.013 | 0.199 | 2.06 | 20.97 | 265 |
| `fusedZScoreSigmoid in-pl.` | 0 | 0.013 | 0.199 | 2.04 | 20.60 | 208 |
| `minMax Float-native` | 4 | 0.002 | 0.013 | 0.120 | 1.29 | 45.33 |
| `sigmoid Float-native` | 4 | 0.015 | 0.156 | 2.82 | 29.47 | 318 |
| `robustNormalised` | 8 | 0.023 | 1.01 | 13.87 | 164 | 1863 |
| `rankNormalised` | 8 | 0.029 | 1.19 | 18.18 | 215 | 2821 |
| `softmax` | 8 | 0.021 | 0.286 | 3.96 | 40.55 | 460 |
| `layerNormalised` | 8 | 0.005 | 0.047 | 0.470 | 4.80 | 93.33 |

Extra bytes per element counts memory *beyond the input array*: 8 = a new `[Double]` result, 4 = a new `[Float]` result, 0 = in-place, ~0.05 = one 64k chunk buffer amortised over 10M elements. `minMax streaming 64k` still returns a full result array (8 B/elem) but its *working* memory is one chunk; `streaming transform chunks` never materialises the result. Sorting methods additionally allocate a sorted copy internally even though the table shows only the result.

## Choosing a strategy

| Your constraint | Choose | Why |
| --- | --- | --- |
| Input must survive unchanged | allocating (`minMaxNormalised`) | Clearest semantics; pay 8 B/elem |
| Memory tight, input disposable | `…InPlace` | Zero extra, fastest linear option |
| Data larger than RAM / arrives as a stream | `StreamingNormaliser` + `ChunkedTransformer` | Constant working memory |
| Half the bandwidth, Float precision enough | `…FloatNative` | 4 B/elem; note sigmoid in Float was *slower* here — measure |
| Several transforms in a row | `fused…` variants | One pass, no intermediate array |
| Latency on big inputs, cores idle | `parallel…` / `Execution.parallel` | Up to ~4x on 4 cores for linear scans |
| Small inputs (< 16k) | plain serial | Dispatch overhead exceeds the win |

Honest caveats: these are best-of runs on a shared VM, so treat the second significant digit as noise. `Float` sigmoid losing to `Double` sigmoid is a real result on this machine (libm path), not a typo — which is the point of measuring on *your* hardware before choosing.
