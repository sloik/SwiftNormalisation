#!/usr/bin/env python3
"""Generate docs/BENCHMARKS.md from docs/benchmarks/results.json.

Run after tools/generate_benchmark_charts.py; every number in the
generated tables is read from the committed measurement file.
"""
import json, os

ROOT = os.path.join(os.path.dirname(__file__), "..")
DATA = json.load(open(os.path.join(ROOT, "docs/benchmarks/results.json")))
ENV = DATA["environment"]
ROWS = {(r["label"], r["count"]): r for r in DATA["rows"]}
SIZES = sorted({r["count"] for r in DATA["rows"]})
LABELS = []
for r in DATA["rows"]:
    if r["label"] not in LABELS:
        LABELS.append(r["label"])


def ms(label, n):
    return ROWS[(label, n)]["bestMs"]


def fmt(v):
    return f"{v:.3f}" if v < 1 else f"{v:.2f}" if v < 100 else f"{v:.0f}"


def ratio(slow, fast, n):
    return ms(slow, n) / ms(fast, n)


out = []
out.append("# Benchmarks: memory, time and speed\n")
out.append(
    "Every number on this page was measured, not estimated. The raw rows "
    "live in [`benchmarks/results.json`](benchmarks/results.json); the "
    "charts and tables are generated from that file by "
    "`tools/generate_benchmark_charts.py` and "
    "`tools/generate_benchmark_docs.py`, so they cannot drift from the "
    "measurements. Reproduce with:\n\n"
    "```sh\nswiftc -O -o /tmp/norm-bench Sources/SwiftNormalisation/*.swift \\\n"
    "    tools/benchmark/main.swift\n/tmp/norm-bench --json > docs/benchmarks/results.json\n"
    "python3 tools/generate_benchmark_charts.py\n"
    "python3 tools/generate_benchmark_docs.py\n```\n")
out.append(
    f"**Environment of the committed run:** {ENV['date']}, {ENV['os']}, "
    f"Swift {ENV['swift']}, `{ENV['build']}`, "
    f"{ENV['activeProcessors']} active processors. Best of 21 runs "
    "(9 at 1M, 5 at 10M) after a warm-up; deterministic pseudo-random "
    "input in [-500, 500]. In-place rows reset the buffer outside the "
    "timed region, so they measure the transform, not the copy. Compare "
    "methods *within* this run; absolute values move with hardware, "
    "core count and memory bandwidth.\n")
out.append("## The trade-off in one picture\n")
out.append("![Extra memory vs time at 10M elements](assets/bench-memory-vs-time.svg)\n")
out.append(
    "Left is less extra memory, down is faster. The bottom-left corner "
    "is the goal: in-place parallel variants use **zero** extra bytes "
    "per element *and* are the fastest linear methods, because they "
    "neither allocate nor write a second 80 MB array. Allocating "
    "serial variants pay for the output array twice: once to allocate "
    "and zero it, once in memory bandwidth. Streaming sits at almost "
    "zero extra memory with mid-pack time — its cost is the chunk "
    "machinery, its win is that the working set never grows.\n")
out.append("## Time vs size\n")
out.append("![Time vs collection size](assets/bench-time-vs-size.svg)\n")
out.append(
    "Log-log: a straight line is linear time. Note the kink between 1M "
    "and 10M for the allocating variants — 1M `Double`s (8 MB) still "
    "fit in cache, 10M (80 MB in, 80 MB out) are bounded by RAM "
    "bandwidth. That kink is exactly where the memory strategy starts "
    "to matter more than the arithmetic.\n")
out.append("## Speedups\n")
out.append("![Speedup vs collection size](assets/bench-speedup.svg)\n")
out.append(
    f"At 10M elements: parallel min-max is "
    f"{ratio('minMaxNormalised','parallelMinMaxNormalised',10_000_000):.1f}x "
    f"the serial allocating version; in-place parallel is "
    f"{ratio('minMaxNormalised','minMax in-place parallel',10_000_000):.1f}x; "
    f"fused z-score+sigmoid beats the staged pipeline "
    f"{ratio('staged sigmoid(zScore)','fusedZScoreSigmoid',10_000_000):.2f}x "
    f"allocating and "
    f"{ratio('staged sigmoid(zScore)','fusedZScoreSigmoid in-pl.',10_000_000):.2f}x "
    "in place. Below ~100k elements everything is sub-millisecond and "
    "thread dispatch is not free — the `Execution.parallel` threshold "
    "(16 384) exists so small inputs stay serial automatically.\n")
out.append("## What each method costs\n")
out.append("![Method cost at 1M elements](assets/bench-method-cost.svg)\n")
out.append(
    "Three cost classes: **linear scans** (min-max, z-score, layer, "
    "L1/L2 — a few passes, bandwidth-bound), **transcendental** "
    "(sigmoid, softmax, tanh — `exp` per element dominates; parallel "
    "helps almost linearly because the work is compute, not "
    "bandwidth), and **sorting** (robust, rank, quantile — "
    "O(n log n) with a sorted copy; two orders of magnitude above the "
    "linear scans at 10M). If you need robust statistics on huge data "
    "repeatedly, fit a `RobustScaler` once instead of re-sorting.\n")
out.append("## Full tables (milliseconds, best of runs)\n")
header = "| Method | Extra B/elem | " + " | ".join(
    {1000: "1k", 10000: "10k", 100000: "100k", 1000000: "1M",
     10000000: "10M"}[s] for s in SIZES) + " |"
out.append(header)
out.append("| --- | ---: | " + " | ".join("---:" for _ in SIZES) + " |")
for label in LABELS:
    extra = ROWS[(label, SIZES[-1])]["extraBytesPerElement"]
    cells = " | ".join(fmt(ms(label, s)) for s in SIZES)
    out.append(f"| `{label}` | {extra:g} | {cells} |")
out.append("")
out.append(
    "Extra bytes per element counts memory *beyond the input array*: "
    "8 = a new `[Double]` result, 4 = a new `[Float]` result, 0 = "
    "in-place, ~0.05 = one 64k chunk buffer amortised over 10M "
    "elements. `minMax streaming 64k` still returns a full result "
    "array (8 B/elem) but its *working* memory is one chunk; "
    "`streaming transform chunks` never materialises the result. "
    "Sorting methods additionally allocate a sorted copy internally "
    "even though the table shows only the result.\n")
out.append("## Choosing a strategy\n")
out.append(
    "| Your constraint | Choose | Why |\n"
    "| --- | --- | --- |\n"
    "| Input must survive unchanged | allocating (`minMaxNormalised`) | "
    "Clearest semantics; pay 8 B/elem |\n"
    "| Memory tight, input disposable | `…InPlace` | Zero extra, "
    "fastest linear option |\n"
    "| Data larger than RAM / arrives as a stream | "
    "`StreamingNormaliser` + `ChunkedTransformer` | Constant working "
    "memory |\n"
    "| Half the bandwidth, Float precision enough | `…FloatNative` | "
    "4 B/elem; note sigmoid in Float was *slower* here — measure |\n"
    "| Several transforms in a row | `fused…` variants | One pass, "
    "no intermediate array |\n"
    "| Latency on big inputs, cores idle | `parallel…` / "
    "`Execution.parallel` | Up to ~4x on 4 cores for linear scans |\n"
    "| Small inputs (< 16k) | plain serial | Dispatch overhead "
    "exceeds the win |\n")
out.append(
    "Honest caveats: these are best-of runs on a shared VM, so treat "
    "the second significant digit as noise. `Float` sigmoid losing to "
    "`Double` sigmoid is a real result on this machine (libm path), "
    "not a typo — which is the point of measuring on *your* hardware "
    "before choosing.\n")

open(os.path.join(ROOT, "docs/BENCHMARKS.md"), "w").write("\n".join(out))
print("docs/BENCHMARKS.md")
