#!/usr/bin/env python3
"""Generate benchmark charts from docs/benchmarks/results.json.

The numbers come from tools/benchmark/main.swift --json, so the pictures
cannot drift from the measured data committed next to them:

    swiftc -O -o /tmp/norm-bench Sources/SwiftNormalisation/*.swift \
        tools/benchmark/main.swift
    /tmp/norm-bench --json > docs/benchmarks/results.json
    python3 tools/generate_benchmark_charts.py
"""
import json, math, os

ROOT = os.path.join(os.path.dirname(__file__), "..")
DATA = json.load(open(os.path.join(ROOT, "docs/benchmarks/results.json")))
OUT = os.path.join(ROOT, "docs/assets")
AXIS, GRID = "#8b949e", "#8b949e"
COLORS = ["#2f81f7", "#f0883e", "#3fb950", "#bc8cff", "#f778ba", "#39c5cf", "#d29922"]
FONT = "font-family='-apple-system, Segoe UI, Helvetica, Arial, sans-serif'"
ROWS = {(r["label"], r["count"]): r for r in DATA["rows"]}
SIZES = sorted({r["count"] for r in DATA["rows"]})


def esc(s):
    return s.replace("&", "&amp;").replace("<", "&lt;")


class Plot:
    def __init__(self, title, x_label, y_label, w=720, h=400):
        self.w, self.h, self.l, self.r, self.t, self.b = w, h, 70, w - 170, 36, h - 48
        self.parts = [f"<svg xmlns='http://www.w3.org/2000/svg' width='{w}' height='{h}' "
                      f"viewBox='0 0 {w} {h}' role='img' aria-label='{esc(title)}'>",
                      f"<title>{esc(title)}</title>",
                      f"<text x='{w/2}' y='20' text-anchor='middle' font-size='14' "
                      f"font-weight='600' fill='{AXIS}' {FONT}>{esc(title)}</text>"]
        self.x_label, self.y_label = x_label, y_label
        self.legend_y = self.t + 6

    def axes(self, x_ticks, y_ticks, px, py):
        for v, label in y_ticks:
            y = py(v)
            self.parts.append(f"<line x1='{self.l}' y1='{y:.1f}' x2='{self.r}' y2='{y:.1f}' "
                              f"stroke='{GRID}' stroke-opacity='0.25'/>"
                              f"<text x='{self.l-6}' y='{y+4:.1f}' text-anchor='end' "
                              f"font-size='11' fill='{AXIS}' {FONT}>{label}</text>")
        for v, label in x_ticks:
            x = px(v)
            self.parts.append(f"<line x1='{x:.1f}' y1='{self.t}' x2='{x:.1f}' y2='{self.b}' "
                              f"stroke='{GRID}' stroke-opacity='0.25'/>"
                              f"<text x='{x:.1f}' y='{self.b+16}' text-anchor='middle' "
                              f"font-size='11' fill='{AXIS}' {FONT}>{label}</text>")
        self.parts.append(f"<line x1='{self.l}' y1='{self.b}' x2='{self.r}' y2='{self.b}' stroke='{AXIS}'/>"
                          f"<line x1='{self.l}' y1='{self.t}' x2='{self.l}' y2='{self.b}' stroke='{AXIS}'/>"
                          f"<text x='{(self.l+self.r)/2}' y='{self.h-6}' text-anchor='middle' "
                          f"font-size='12' fill='{AXIS}' {FONT}>{esc(self.x_label)}</text>"
                          f"<text x='16' y='{(self.t+self.b)/2}' text-anchor='middle' font-size='12' "
                          f"fill='{AXIS}' {FONT} transform='rotate(-90 16 {(self.t+self.b)/2})'>"
                          f"{esc(self.y_label)}</text>")

    def legend(self, label, color):
        y = self.legend_y; self.legend_y += 18
        self.parts.append(f"<line x1='{self.r+12}' y1='{y-4}' x2='{self.r+34}' y2='{y-4}' "
                          f"stroke='{color}' stroke-width='2.5'/>"
                          f"<text x='{self.r+40}' y='{y}' font-size='11' fill='{AXIS}' "
                          f"{FONT}>{esc(label)}</text>")

    def save(self, name):
        self.parts.append("</svg>")
        open(os.path.join(OUT, name), "w").write("\n".join(self.parts) + "\n")
        print(name)


def log_map(vmin, vmax, pmin, pmax):
    a, b = math.log10(vmin), math.log10(vmax)
    return lambda v: pmin + (math.log10(max(v, vmin)) - a) / (b - a) * (pmax - pmin)


def fmt_size(n):
    return {1000: "1k", 10000: "10k", 100000: "100k", 1000000: "1M", 10000000: "10M"}[n]


# 1. Time vs size, log-log.
series = ["minMaxNormalised", "parallelMinMaxNormalised", "minMax in-place serial",
          "minMax in-place parallel", "streaming transform chunks", "parallelSigmoid",
          "rankNormalised"]
p = Plot("Time vs collection size (log-log, best of runs)", "elements", "milliseconds")
px = log_map(1000, 10_000_000, p.l, p.r)
py = log_map(0.001, 10000, p.b, p.t)
p.axes([(s, fmt_size(s)) for s in SIZES],
       [(v, f"{v:g}") for v in [0.001, 0.01, 0.1, 1, 10, 100, 1000, 10000]], px, py)
for i, label in enumerate(series):
    pts = " ".join(f"{px(s):.1f},{py(ROWS[(label, s)]['bestMs']):.1f}" for s in SIZES)
    p.parts.append(f"<polyline points='{pts}' fill='none' stroke='{COLORS[i]}' stroke-width='2.5'/>")
    for s in SIZES:
        p.parts.append(f"<circle cx='{px(s):.1f}' cy='{py(ROWS[(label,s)]['bestMs']):.1f}' "
                       f"r='3' fill='{COLORS[i]}'/>")
    p.legend(label, COLORS[i])
p.save("bench-time-vs-size.svg")

# 2. Memory vs time at 10M: the trade-off in one picture.
p = Plot("Extra memory vs time at 10M elements", "extra bytes / element", "milliseconds (log)")
px = lambda v: p.l + v / 9 * (p.r - p.l)
py = log_map(1, 10000, p.b, p.t)
p.axes([(v, f"{v:g}") for v in [0, 2, 4, 6, 8]],
       [(v, f"{v:g}") for v in [1, 10, 100, 1000, 10000]], px, py)
labels10 = [r for r in DATA["rows"] if r["count"] == 10_000_000]
for i, r in enumerate(labels10):
    x = px(r["extraBytesPerElement"]) + ((i % 5) - 2) * 7
    y = py(r["bestMs"])
    anchor = "end" if r["extraBytesPerElement"] >= 4 else "start"
    tx = x - 8 if anchor == "end" else x + 8
    p.parts.append(f"<circle cx='{x:.1f}' cy='{y:.1f}' r='5' fill='{COLORS[i % len(COLORS)]}' fill-opacity='0.85'/>"
                   f"<text x='{tx:.1f}' y='{y+4:.1f}' text-anchor='{anchor}' font-size='10' fill='{AXIS}' {FONT}>{esc(r['label'])}</text>")
p.r = p.w - 16
p.save("bench-memory-vs-time.svg")

# 3. Speedups vs size.
pairs = [("parallel min-max / serial", "minMaxNormalised", "parallelMinMaxNormalised"),
         ("in-place parallel / allocating serial", "minMaxNormalised", "minMax in-place parallel"),
         ("parallel sigmoid / serial", "sigmoid (serial map)", "parallelSigmoid"),
         ("fused / staged sigmoid(z-score)", "staged sigmoid(zScore)", "fusedZScoreSigmoid")]
p = Plot("Speedup vs collection size", "elements", "x faster")
px = log_map(1000, 10_000_000, p.l, p.r)
py = lambda v: p.b - v / 12 * (p.b - p.t)
p.axes([(s, fmt_size(s)) for s in SIZES], [(v, f"{v:g}x") for v in [0, 2, 4, 6, 8, 10, 12]], px, py)
for i, (name, slow, fast) in enumerate(pairs):
    pts = []
    for s in SIZES:
        ratio = ROWS[(slow, s)]["bestMs"] / ROWS[(fast, s)]["bestMs"]
        pts.append(f"{px(s):.1f},{py(min(ratio, 12)):.1f}")
    p.parts.append(f"<polyline points='{' '.join(pts)}' fill='none' stroke='{COLORS[i]}' stroke-width='2.5'/>")
    p.legend(name, COLORS[i])
p.save("bench-speedup.svg")

# 4. Method cost at 1M, horizontal log bars.
rows1m = sorted([r for r in DATA["rows"] if r["count"] == 1_000_000],
                key=lambda r: r["bestMs"])
w, row_h, left, right = 720, 22, 230, 640
h = 60 + row_h * len(rows1m)
parts = [f"<svg xmlns='http://www.w3.org/2000/svg' width='{w}' height='{h}' viewBox='0 0 {w} {h}' "
         f"role='img' aria-label='Method cost at 1M elements'>",
         f"<title>Method cost at 1M elements</title>",
         f"<text x='{w/2}' y='20' text-anchor='middle' font-size='14' font-weight='600' "
         f"fill='{AXIS}' {FONT}>Method cost at 1M elements (log scale)</text>"]
lo, hi = math.log10(0.05), math.log10(1000)
for i, r in enumerate(rows1m):
    y = 40 + i * row_h
    bw = (math.log10(max(r["bestMs"], 0.05)) - lo) / (hi - lo) * (right - left)
    parts.append(f"<text x='{left-8}' y='{y+13}' text-anchor='end' font-size='11' fill='{AXIS}' "
                 f"{FONT}>{esc(r['label'])}</text>"
                 f"<rect x='{left}' y='{y+2}' width='{max(bw,2):.1f}' height='14' rx='3' "
                 f"fill='{COLORS[i % len(COLORS)]}' fill-opacity='0.85'/>"
                 f"<text x='{left+bw+6:.1f}' y='{y+13}' font-size='11' fill='{AXIS}' "
                 f"{FONT}>{r['bestMs']:.2f} ms</text>")
parts.append("</svg>")
open(os.path.join(OUT, "bench-method-cost.svg"), "w").write("\n".join(parts) + "\n")
print("bench-method-cost.svg")
