#!/usr/bin/env python3
"""Compare benchmark results against the committed baseline.

    swiftc -O tools/benchmark/main.swift -o /tmp/bench
    /tmp/bench --json > /tmp/results.json
    python3 tools/compare_benchmarks.py /tmp/results.json

Baseline: `docs/benchmarks/baseline.json` (same shape as
`docs/benchmarks/results.json`, plus provenance metadata). A row
regresses when its best time is more than `--threshold` percent
(default 25) slower than baseline. Runner noise makes small counts
unreliable, so rows below `--min-count` (default 100000) only warn.
Exit code 1 on any regression at or above the minimum count.
"""
import argparse
import json
import os
import sys

ROOT = os.path.join(os.path.dirname(__file__), "..")
BASELINE = os.path.join(ROOT, "docs", "benchmarks", "baseline.json")


def rows(path):
    data = json.load(open(path))
    return {(r["label"], r["count"]): r["bestMs"] for r in data["rows"]}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("results")
    ap.add_argument("--baseline", default=BASELINE)
    ap.add_argument("--threshold", type=float, default=25.0)
    ap.add_argument("--min-count", type=int, default=100000)
    args = ap.parse_args()

    base = rows(args.baseline)
    new = rows(args.results)
    regressions, warnings, missing = [], [], []
    for key, base_ms in sorted(base.items()):
        if key not in new:
            missing.append(key)
            continue
        change = (new[key] - base_ms) / base_ms * 100 if base_ms else 0.0
        if change > args.threshold:
            line = (f"{key[0]} @ {key[1]}: {base_ms:.3f} ms -> "
                    f"{new[key]:.3f} ms ({change:+.1f}%)")
            (regressions if key[1] >= args.min_count else warnings).append(line)
    for line in warnings:
        print(f"warn (small count, noise): {line}")
    for key in missing:
        print(f"missing row: {key[0]} @ {key[1]}")
    for line in regressions:
        print(f"REGRESSION: {line}")
    if regressions:
        print(f"\n{len(regressions)} regression(s) over "
              f"{args.threshold:.0f}% vs baseline")
        return 1
    print(f"no regressions over {args.threshold:.0f}% "
          f"({len(base)} baseline rows compared)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
