#!/usr/bin/env python3
"""Generate the SVG charts embedded in README.md.

The curves are computed from the same formulas the library implements, so
the pictures cannot drift from the code. Run from the repository root:

    python3 tools/generate_readme_charts.py
"""

import math
import os

OUT = os.path.join(os.path.dirname(__file__), "..", "docs", "assets")

# Palette chosen to stay legible on GitHub's light and dark themes:
# transparent background, mid-grey axes/labels, saturated series colours.
AXIS = "#8b949e"
GRID = "#8b949e"
GRID_OPACITY = "0.25"
BLUE = "#2f81f7"
ORANGE = "#f0883e"
GREEN = "#3fb950"
PURPLE = "#bc8cff"
FONT = "font-family='-apple-system, Segoe UI, Helvetica, Arial, sans-serif'"


def scale(number, min_measure, max_measure, min_scale, max_scale):
    return (max_scale - min_scale) * ((number - min_measure) / (max_measure - min_measure)) + min_scale


def clamped_scale(number, min_measure, max_measure, min_scale, max_scale):
    scaled = scale(number, min_measure, max_measure, min_scale, max_scale)
    return min(max(scaled, min(min_scale, max_scale)), max(min_scale, max_scale))


def sigmoid(number):
    return 1 / (1 + math.exp(-number))


def logarithmic_scale(number, min_measure, max_measure, min_scale, max_scale):
    return scale(math.log(number), math.log(min_measure), math.log(max_measure), min_scale, max_scale)


class Chart:
    """A minimal line chart: axes, gridlines, labelled ticks, legend."""

    def __init__(self, width, height, x_range, y_range, x_label, y_label,
                 x_ticks, y_ticks, title):
        self.width, self.height = width, height
        self.left, self.right = 56, width - 16
        self.top, self.bottom = 34, height - 44
        self.x0, self.x1 = x_range
        self.y0, self.y1 = y_range
        self.parts = [
            f"<svg xmlns='http://www.w3.org/2000/svg' width='{width}' height='{height}' "
            f"viewBox='0 0 {width} {height}' role='img' aria-label='{title}'>",
            f"<title>{title}</title>",
            f"<text x='{width / 2}' y='20' text-anchor='middle' font-size='14' "
            f"font-weight='600' fill='{AXIS}' {FONT}>{title}</text>",
        ]
        for tick in y_ticks:
            y = self.py(tick)
            self.parts.append(
                f"<line x1='{self.left}' y1='{y:.1f}' x2='{self.right}' y2='{y:.1f}' "
                f"stroke='{GRID}' stroke-opacity='{GRID_OPACITY}'/>"
                f"<text x='{self.left - 6}' y='{y + 4:.1f}' text-anchor='end' "
                f"font-size='11' fill='{AXIS}' {FONT}>{tick:g}</text>")
        for tick in x_ticks:
            x = self.px(tick)
            self.parts.append(
                f"<line x1='{x:.1f}' y1='{self.top}' x2='{x:.1f}' y2='{self.bottom}' "
                f"stroke='{GRID}' stroke-opacity='{GRID_OPACITY}'/>"
                f"<text x='{x:.1f}' y='{self.bottom + 16}' text-anchor='middle' "
                f"font-size='11' fill='{AXIS}' {FONT}>{tick:g}</text>")
        self.parts.append(
            f"<line x1='{self.left}' y1='{self.bottom}' x2='{self.right}' y2='{self.bottom}' stroke='{AXIS}'/>"
            f"<line x1='{self.left}' y1='{self.top}' x2='{self.left}' y2='{self.bottom}' stroke='{AXIS}'/>"
            f"<text x='{(self.left + self.right) / 2}' y='{height - 6}' text-anchor='middle' "
            f"font-size='12' fill='{AXIS}' {FONT}>{x_label}</text>"
            f"<text x='14' y='{(self.top + self.bottom) / 2}' text-anchor='middle' font-size='12' "
            f"fill='{AXIS}' {FONT} transform='rotate(-90 14 {(self.top + self.bottom) / 2})'>{y_label}</text>")
        self.legend_y = self.top + 6

    def px(self, x):
        return self.left + (x - self.x0) / (self.x1 - self.x0) * (self.right - self.left)

    def py(self, y):
        return self.bottom - (y - self.y0) / (self.y1 - self.y0) * (self.bottom - self.top)

    def series(self, points, colour, label, dashed=False, width=2.5):
        path = " ".join(
            f"{'M' if i == 0 else 'L'}{self.px(x):.1f},{self.py(y):.1f}"
            for i, (x, y) in enumerate(points))
        dash = " stroke-dasharray='5,4'" if dashed else ""
        self.parts.append(
            f"<path d='{path}' fill='none' stroke='{colour}' stroke-width='{width}'{dash}/>")
        lx = self.left + 12
        self.parts.append(
            f"<line x1='{lx}' y1='{self.legend_y}' x2='{lx + 22}' y2='{self.legend_y}' "
            f"stroke='{colour}' stroke-width='2.5'{dash}/>"
            f"<text x='{lx + 28}' y='{self.legend_y + 4}' font-size='12' "
            f"fill='{AXIS}' {FONT}>{label}</text>")
        self.legend_y += 18

    def marker(self, x, y, colour, label):
        self.parts.append(
            f"<circle cx='{self.px(x):.1f}' cy='{self.py(y):.1f}' r='4' fill='{colour}'/>"
            f"<text x='{self.px(x) + 8:.1f}' y='{self.py(y) - 8:.1f}' font-size='11' "
            f"fill='{AXIS}' {FONT}>{label}</text>")

    def annotation(self, x, y, text, anchor="middle"):
        self.parts.append(
            f"<text x='{self.px(x):.1f}' y='{self.py(y):.1f}' text-anchor='{anchor}' "
            f"font-size='11' fill='{AXIS}' {FONT}>{text}</text>")

    def asymptote(self, y, label, label_dy=0.045):
        self.parts.append(
            f"<line x1='{self.left}' y1='{self.py(y):.1f}' x2='{self.right}' "
            f"y2='{self.py(y):.1f}' stroke='{AXIS}' stroke-dasharray='2,4'/>")
        self.annotation(self.x1 - 0.15, y + label_dy, label, anchor="end")

    def save(self, name):
        self.parts.append("</svg>")
        path = os.path.join(OUT, name)
        with open(path, "w", encoding="utf-8") as handle:
            handle.write("\n".join(self.parts) + "\n")
        print("wrote", os.path.normpath(path))


def sampled(function, start, stop, steps=120):
    return [(start + (stop - start) * i / steps,
             function(start + (stop - start) * i / steps)) for i in range(steps + 1)]


def linear_vs_clamped():
    chart = Chart(640, 360, (60, 120), (-60, 210),
                  "input (measure range 80...100)", "scaled to 0...100",
                  [60, 80, 90, 100, 120], [-50, 0, 50, 100, 150, 200],
                  "scale extrapolates, clampedScale stops at the bounds")
    chart.series(sampled(lambda x: scale(x, 80, 100, 0, 100), 60, 120),
                 BLUE, "scale")
    chart.series(sampled(lambda x: clamped_scale(x, 80, 100, 0, 100), 60, 120),
                 ORANGE, "clampedScale", dashed=True)
    chart.marker(90, 50, BLUE, "90 → 50")
    chart.marker(110, 150, BLUE, "110 → 150")
    chart.marker(110, 100, ORANGE, "110 → 100")
    chart.save("linear-vs-clamped.svg")


def sigmoid_and_zscore():
    """Two stacked panels sharing the input axis.

    One shared axis squashed the sigmoid's S flat (its whole output range
    is 0...1 against the z-score's unbounded line), so each method gets
    its own panel: the sigmoid fills its panel and the S shape, the
    asymptotes and the steep middle are what you see.
    """
    top = Chart(640, 320, (-8, 8), (-0.08, 1.08),
                "input", "sigmoid output",
                [-8, -6, -4, -2, 0, 2, 4, 6, 8],
                [0, 0.25, 0.5, 0.75, 1],
                "sigmoid: the S-curve soft-clamps into (0, 1)")
    top.asymptote(1, "approaches 1, never reaches it", label_dy=-0.075)
    top.asymptote(0, "approaches 0")
    top.series(sampled(sigmoid, -8, 8, steps=240), GREEN, "sigmoid", width=3.5)
    top.marker(-4, sigmoid(-4), GREEN, "-4 \u2192 0.018")
    top.marker(0, 0.5, GREEN, "0 \u2192 0.5 (steepest here)")
    top.marker(4, sigmoid(4), GREEN, "4 \u2192 0.982")

    bottom = Chart(640, 230, (-8, 8), (-3.2, 3.2),
                   "input", "z-score output",
                   [-8, -6, -4, -2, 0, 2, 4, 6, 8],
                   [-3, -2, -1, 0, 1, 2, 3],
                   "zScore (mean 0, sd 2): a straight line, unbounded")
    bottom.series(sampled(lambda x: x / 2, -8, 8), PURPLE, "zScore")
    bottom.marker(4, 2, PURPLE, "4 \u2192 2 sd above the mean")

    width, height = 640, 320 + 230
    parts = [
        f"<svg xmlns='http://www.w3.org/2000/svg' width='{width}' height='{height}' "
        f"viewBox='0 0 {width} {height}' role='img' "
        "aria-label='sigmoid S-curve soft-clamping into (0, 1), above the "
        "unbounded zScore line'>",
        "<title>sigmoid soft-clamps into (0, 1); zScore is unbounded</title>",
    ]
    # Each panel's own <svg> wrapper is dropped; its drawing is grouped
    # and the lower panel shifted below the upper one.
    for chart, offset in ((top, 0), (bottom, 320)):
        parts.append(f"<g transform='translate(0,{offset})'>")
        parts.extend(chart.parts[2:])  # skip <svg> and <title>
        parts.append("</g>")
    parts.append("</svg>")
    path = os.path.join(OUT, "sigmoid-zscore.svg")
    with open(path, "w", encoding="utf-8") as handle:
        handle.write("\n".join(parts) + "\n")
    print("wrote", os.path.normpath(path))


def logarithmic_vs_linear():
    chart = Chart(640, 360, (1, 1000), (0, 1.05),
                  "input (measure range 1...1000)", "scaled to 0...1",
                  [1, 250, 500, 750, 1000], [0, 0.25, 0.5, 0.75, 1],
                  "logarithmicScale: equal ratios, equal steps")
    chart.series(sampled(lambda x: scale(x, 1, 1000, 0, 1), 1, 1000),
                 BLUE, "scale (linear)")
    chart.series(sampled(lambda x: logarithmic_scale(x, 1, 1000, 0, 1), 1, 1000),
                 ORANGE, "logarithmicScale", dashed=True)
    for value in (10, 100):
        chart.marker(value, logarithmic_scale(value, 1, 1000, 0, 1),
                     ORANGE, f"{value} → {logarithmic_scale(value, 1, 1000, 0, 1):.2f}")
    chart.save("logarithmic-vs-linear.svg")


def collections():
    values = [10, 20, 30, 60]
    lowest, highest = min(values), max(values)
    min_max = [scale(v, lowest, highest, 0, 1) for v in values]
    mean = sum(values) / len(values)
    sd = math.sqrt(sum((v - mean) ** 2 for v in values) / len(values))
    z_scores = [(v - mean) / sd for v in values]

    width, height = 640, 360
    left, right, top, bottom = 56, width - 16, 34, height - 44
    y0, y1 = -1.6, 2.1

    def py(y):
        return bottom - (y - y0) / (y1 - y0) * (bottom - top)

    parts = [
        f"<svg xmlns='http://www.w3.org/2000/svg' width='{width}' height='{height}' "
        f"viewBox='0 0 {width} {height}' role='img' "
        f"aria-label='minMaxNormalised and zScoreNormalised of [10, 20, 30, 60]'>",
        "<title>minMaxNormalised and zScoreNormalised of [10, 20, 30, 60]</title>",
        f"<text x='{width / 2}' y='20' text-anchor='middle' font-size='14' "
        f"font-weight='600' fill='{AXIS}' {FONT}>"
        "One collection, two normalisations: [10, 20, 30, 60]</text>",
    ]
    for tick in (-1, -0.5, 0, 0.5, 1, 1.5, 2):
        parts.append(
            f"<line x1='{left}' y1='{py(tick):.1f}' x2='{right}' y2='{py(tick):.1f}' "
            f"stroke='{GRID}' stroke-opacity='{GRID_OPACITY}'/>"
            f"<text x='{left - 6}' y='{py(tick) + 4:.1f}' text-anchor='end' "
            f"font-size='11' fill='{AXIS}' {FONT}>{tick:g}</text>")
    parts.append(
        f"<line x1='{left + 12}' y1='{top + 6}' x2='{left + 34}' y2='{top + 6}' "
        f"stroke='{BLUE}' stroke-width='10'/>"
        f"<text x='{left + 40}' y='{top + 10}' font-size='12' fill='{AXIS}' {FONT}>minMaxNormalised</text>"
        f"<line x1='{left + 12}' y1='{top + 24}' x2='{left + 34}' y2='{top + 24}' "
        f"stroke='{PURPLE}' stroke-width='10'/>"
        f"<text x='{left + 40}' y='{top + 28}' font-size='12' fill='{AXIS}' {FONT}>zScoreNormalised</text>")
    group_width = (right - left) / len(values)
    bar_width = 34
    for i, (value, mm, zs) in enumerate(zip(values, min_max, z_scores)):
        centre = left + group_width * (i + 0.5)
        for offset, result, colour in ((-bar_width - 3, mm, BLUE), (3, zs, PURPLE)):
            x = centre + offset
            y_top, y_zero = py(max(result, 0)), py(0)
            parts.append(
                f"<rect x='{x:.1f}' y='{y_top:.1f}' width='{bar_width}' "
                f"height='{abs(py(result) - y_zero):.1f}' fill='{colour}'/>"
                f"<text x='{x + bar_width / 2:.1f}' y='{py(result) - 6 if result >= 0 else py(result) + 16:.1f}' "
                f"text-anchor='middle' font-size='11' fill='{AXIS}' {FONT}>{result:.2f}</text>")
        parts.append(
            f"<text x='{centre:.1f}' y='{bottom + 16}' text-anchor='middle' "
            f"font-size='12' fill='{AXIS}' {FONT}>{value}</text>")
    parts.append(
        f"<line x1='{left}' y1='{py(0):.1f}' x2='{right}' y2='{py(0):.1f}' stroke='{AXIS}'/>"
        f"<text x='{(left + right) / 2}' y='{height - 6}' text-anchor='middle' "
        f"font-size='12' fill='{AXIS}' {FONT}>original value</text>"
        "</svg>")
    path = os.path.join(OUT, "collections.svg")
    with open(path, "w", encoding="utf-8") as handle:
        handle.write("\n".join(parts) + "\n")
    print("wrote", os.path.normpath(path))


def soft_clamps():
    chart = Chart(640, 360, (-4, 4), (-1.1, 1.1),
                  "input", "output",
                  [-4, -2, 0, 2, 4], [-1, -0.5, 0, 0.5, 1],
                  "Soft clamps: tanh, softsign, arctan and sigmoid")
    chart.series(sampled(math.tanh, -4, 4, steps=240), BLUE, "tanh")
    chart.series(sampled(lambda x: x / (1 + abs(x)), -4, 4, steps=240),
                 ORANGE, "softsign", dashed=True)
    chart.series(sampled(lambda x: math.atan(x) / math.pi + 0.5, -4, 4, steps=240),
                 PURPLE, "arctanNormalised (0...1)")
    chart.series(sampled(sigmoid, -4, 4, steps=240), GREEN, "sigmoid (0...1)")
    chart.save("soft-clamps.svg")


def robust_outlier():
    # One outlier: min-max compresses the bulk, robust keeps its spread,
    # winsorised min-max caps the outlier at 1.
    values = [10, 12, 14, 16, 100]
    lowest, highest = min(values), max(values)
    min_max = [scale(v, lowest, highest, 0, 1) for v in values]
    ordered = sorted(values)
    def quantile(probability):
        position = probability * (len(ordered) - 1)
        lower = int(math.floor(position))
        upper = min(lower + 1, len(ordered) - 1)
        return ordered[lower] + (ordered[upper] - ordered[lower]) * (position - lower)
    median, iqr = quantile(0.5), quantile(0.75) - quantile(0.25)
    robust = [(v - median) / iqr for v in values]
    cap = quantile(0.75)
    winsorised = [scale(min(v, cap), lowest, cap, 0, 1) for v in values]

    width, height = 640, 380
    left, right, top, bottom = 56, width - 16, 54, height - 44
    y0, y1 = -1.6, 3.4
    def py(y):
        return bottom - (y - y0) / (y1 - y0) * (bottom - top)
    parts = [
        f"<svg xmlns='http://www.w3.org/2000/svg' width='{width}' height='{height}' "
        f"viewBox='0 0 {width} {height}' role='img' "
        "aria-label='min-max, robust and winsorised min-max with an outlier'>",
        "<title>Outlier handling: [10, 12, 14, 16, 100]</title>",
        f"<text x='{width / 2}' y='20' text-anchor='middle' font-size='14' "
        f"font-weight='600' fill='{AXIS}' {FONT}>"
        "One outlier, three answers: [10, 12, 14, 16, 100]</text>",
    ]
    for tick in (-1, 0, 1, 2, 3):
        parts.append(
            f"<line x1='{left}' y1='{py(tick):.1f}' x2='{right}' y2='{py(tick):.1f}' "
            f"stroke='{GRID}' stroke-opacity='{GRID_OPACITY}'/>"
            f"<text x='{left - 6}' y='{py(tick) + 4:.1f}' text-anchor='end' "
            f"font-size='11' fill='{AXIS}' {FONT}>{tick:g}</text>")
    legend = [(BLUE, "min-max"), (GREEN, "robust"), (ORANGE, "winsorised min-max")]
    for i, (colour, label) in enumerate(legend):
        x = left + 12 + i * 150
        parts.append(
            f"<line x1='{x}' y1='{top - 16}' x2='{x + 22}' y2='{top - 16}' "
            f"stroke='{colour}' stroke-width='10'/>"
            f"<text x='{x + 28}' y='{top - 12}' font-size='11' fill='{AXIS}' {FONT}>{label}</text>")
    group_width = (right - left) / len(values)
    bar_width = 24
    for i, value in enumerate(values):
        centre = left + group_width * (i + 0.5)
        for j, (result, colour) in enumerate(
                zip((min_max[i], robust[i], winsorised[i]), (BLUE, GREEN, ORANGE))):
            x = centre + (j - 1.5) * (bar_width + 3) + 1.5
            parts.append(
                f"<rect x='{x:.1f}' y='{py(max(result, 0)):.1f}' width='{bar_width}' "
                f"height='{abs(py(result) - py(0)):.1f}' fill='{colour}'/>"
                f"<text x='{x + bar_width / 2:.1f}' "
                f"y='{py(result) - 5 if result >= 0 else py(result) + 14:.1f}' "
                f"text-anchor='middle' font-size='10' fill='{AXIS}' {FONT}>{result:.2f}</text>")
        parts.append(
            f"<text x='{centre:.1f}' y='{bottom + 16}' text-anchor='middle' "
            f"font-size='12' fill='{AXIS}' {FONT}>{value}</text>")
    parts.append(
        f"<line x1='{left}' y1='{py(0):.1f}' x2='{right}' y2='{py(0):.1f}' stroke='{AXIS}'/>"
        f"<text x='{(left + right) / 2}' y='{height - 6}' text-anchor='middle' "
        f"font-size='12' fill='{AXIS}' {FONT}>original value</text></svg>")
    path = os.path.join(OUT, "robust-outlier.svg")
    with open(path, "w", encoding="utf-8") as handle:
        handle.write("\n".join(parts) + "\n")
    print("wrote", os.path.normpath(path))


def power_transforms():
    chart = Chart(640, 360, (0, 16), (-0.2, 4.4),
                  "input", "transformed",
                  [0, 4, 8, 12, 16], [0, 1, 2, 3, 4],
                  "Power transforms pull in a long right tail")
    chart.series(sampled(lambda x: 2 * (math.sqrt(x + 1) - 1), 0, 16, steps=240),
                 BLUE, "Yeo-Johnson lambda=0.5 (also negative x)")
    chart.series(sampled(lambda x: 2 * (math.sqrt(x) - 1) if x > 0 else -2,
                         0.01, 16, steps=240),
                 ORANGE, "Box-Cox lambda=0.5 (positive x)", dashed=True)
    chart.series(sampled(lambda x: math.log1p(x), 0, 16, steps=240),
                 GREEN, "Yeo-Johnson lambda=0 (log1p)")
    chart.save("power-transforms.svg")


def configured_sigmoid():
    chart = Chart(640, 360, (-6, 6), (-0.05, 1.05),
                  "input", "sigmoid",
                  [-6, -3, 0, 3, 6], [0, 0.5, 1],
                  "Sigmoid steepness and centre are configuration")
    chart.series(sampled(lambda x: sigmoid(0.5 * x), -6, 6, steps=240),
                 GREEN, "steepness 0.5, centre 0 (gentle)")
    chart.series(sampled(sigmoid, -6, 6, steps=240),
                 BLUE, "steepness 1, centre 0 (default)")
    chart.series(sampled(lambda x: sigmoid(3 * x), -6, 6, steps=240),
                 ORANGE, "steepness 3, centre 0 (sharp)")
    chart.series(sampled(lambda x: sigmoid(x - 2), -6, 6, steps=240),
                 PURPLE, "steepness 1, centre 2 (shifted)", dashed=True)
    chart.save("configured-sigmoid.svg")


def bar_chart(name, title, labels, series, y_range, y_ticks, x_label, value_format="{:.2f}"):
    """Grouped bars: series is [(colour, legend, [values]), ...]."""
    width, height = 640, 380
    left, right, top, bottom = 56, width - 16, 58, height - 44
    y0, y1 = y_range
    def py(y):
        return bottom - (y - y0) / (y1 - y0) * (bottom - top)
    parts = [
        f"<svg xmlns='http://www.w3.org/2000/svg' width='{width}' height='{height}' "
        f"viewBox='0 0 {width} {height}' role='img' aria-label='{title}'>",
        f"<title>{title}</title>",
        f"<text x='{width / 2}' y='20' text-anchor='middle' font-size='14' "
        f"font-weight='600' fill='{AXIS}' {FONT}>{title}</text>",
    ]
    for tick in y_ticks:
        parts.append(
            f"<line x1='{left}' y1='{py(tick):.1f}' x2='{right}' y2='{py(tick):.1f}' "
            f"stroke='{GRID}' stroke-opacity='{GRID_OPACITY}'/>"
            f"<text x='{left - 6}' y='{py(tick) + 4:.1f}' text-anchor='end' "
            f"font-size='11' fill='{AXIS}' {FONT}>{tick:g}</text>")
    legend_x = left + 8
    for colour, legend, _ in series:
        parts.append(
            f"<line x1='{legend_x}' y1='{top - 18}' x2='{legend_x + 20}' y2='{top - 18}' "
            f"stroke='{colour}' stroke-width='10'/>"
            f"<text x='{legend_x + 25}' y='{top - 14}' font-size='11' "
            f"fill='{AXIS}' {FONT}>{legend}</text>")
        legend_x += 34 + 7 * len(legend)
    group_width = (right - left) / len(labels)
    bar_width = min(30, group_width / (len(series) + 0.6))
    for i, label in enumerate(labels):
        centre = left + group_width * (i + 0.5)
        start = centre - bar_width * len(series) / 2
        for j, (colour, _, values) in enumerate(series):
            result = values[i]
            if result is None:  # missing value: mark it, draw no bar
                parts.append(
                    f"<text x='{start + j * bar_width + bar_width / 2:.1f}' "
                    f"y='{py(0) - 8:.1f}' text-anchor='middle' font-size='12' "
                    f"fill='{colour}' {FONT}>?</text>")
                continue
            x = start + j * bar_width
            parts.append(
                f"<rect x='{x:.1f}' y='{py(max(result, 0)):.1f}' width='{bar_width - 3:.1f}' "
                f"height='{abs(py(result) - py(0)):.1f}' fill='{colour}'/>"
                f"<text x='{x + (bar_width - 3) / 2:.1f}' "
                f"y='{py(result) - 5 if result >= 0 else py(result) + 14:.1f}' "
                f"text-anchor='middle' font-size='10' fill='{AXIS}' "
                f"{FONT}>{value_format.format(result)}</text>")
        parts.append(
            f"<text x='{centre:.1f}' y='{bottom + 16}' text-anchor='middle' "
            f"font-size='11' fill='{AXIS}' {FONT}>{label}</text>")
    parts.append(
        f"<line x1='{left}' y1='{py(0):.1f}' x2='{right}' y2='{py(0):.1f}' stroke='{AXIS}'/>"
        f"<text x='{(left + right) / 2}' y='{height - 6}' text-anchor='middle' "
        f"font-size='12' fill='{AXIS}' {FONT}>{x_label}</text></svg>")
    path = os.path.join(OUT, name)
    with open(path, "w", encoding="utf-8") as handle:
        handle.write("\n".join(parts) + "\n")
    print("wrote", os.path.normpath(path))


def shaped_scales():
    chart = Chart(640, 360, (0, 1), (-0.05, 1.08),
                  "clamped progress t", "shaped output",
                  [0, 0.25, 0.5, 0.75, 1], [0, 0.5, 1],
                  "Shaped scales: smoothstep, gamma and piecewise")
    chart.series(sampled(lambda t: t, 0, 1), AXIS, "linear (clampedScale)", dashed=True)
    chart.series(sampled(lambda t: t * t * (3 - 2 * t), 0, 1, steps=240),
                 BLUE, "smoothstep")
    chart.series(sampled(lambda t: t ** 2.2, 0, 1, steps=240),
                 ORANGE, "gammaScale gamma=2.2")
    chart.series(sampled(lambda t: t ** 0.45, 0, 1, steps=240),
                 GREEN, "gammaScale gamma=0.45")
    stops = [(0, 0), (0.3, 0.7), (0.7, 0.8), (1, 1)]
    def piecewise(t):
        for (x0, y0), (x1, y1) in zip(stops, stops[1:]):
            if t <= x1:
                return y0 + (y1 - y0) * (t - x0) / (x1 - x0)
        return 1
    chart.series(sampled(piecewise, 0, 1, steps=240), PURPLE, "piecewiseLinearScale stops")
    for x, y in stops:
        chart.marker(x, y, PURPLE, "")
    chart.save("shaped-scales.svg")


def wrapped_angle():
    chart = Chart(640, 360, (-360, 720), (-200, 380),
                  "input degrees", "wrapped degrees",
                  [-360, 0, 180, 360, 540, 720], [-180, 0, 180, 360],
                  "Angles wrap: [0, 360) and signed [-180, 180)")
    chart.series(sampled(lambda x: x % 360, -360, 720, steps=720),
                 BLUE, "normalisedAngleDegrees")
    chart.series(sampled(lambda x: (x + 180) % 360 - 180, -360, 720, steps=720),
                 ORANGE, "signedAngleDegrees", dashed=True)
    chart.marker(370, 10, BLUE, "370 → 10")
    chart.marker(270, -90, ORANGE, "270 → -90")
    chart.save("wrapped-angle.svg")


def softmax_temperature():
    scores = [1, 2, 3]
    def softmax(temperature):
        weights = [math.exp(s / temperature) for s in scores]
        return [w / sum(weights) for w in weights]
    def sparsemax(values):
        ordered = sorted(values, reverse=True)
        cumulative, support = 0, 0
        for i, value in enumerate(ordered):
            cumulative += value
            if 1 + (i + 1) * value > cumulative:
                support = i + 1
        threshold = (sum(ordered[:support]) - 1) / support
        return [max(v - threshold, 0) for v in values]
    bar_chart("softmax-temperature.svg",
              "Softmax temperature sharpens or flattens; sparsemax zeroes",
              ["score 1", "score 2", "score 3"],
              [(GREEN, "T=2 (flat)", softmax(2)),
               (BLUE, "T=1", softmax(1)),
               (ORANGE, "T=0.5 (sharp)", softmax(0.5)),
               (PURPLE, "sparsemax", sparsemax(scores))],
              (0, 0.95), [0, 0.5, 1], "input score")


def histogram_equalisation():
    # A dark image: most pixels in the low bins. Equalisation spreads the
    # occupied levels over the full range by rank.
    bins = ["0-31", "32-63", "64-95", "96-127", "128-159", "160-191", "192-223", "224-255"]
    counts = [42, 28, 14, 8, 4, 2, 1, 1]
    total = sum(counts)
    cumulative, equalised = 0, []
    for count in counts:
        cumulative += count
        equalised.append(cumulative / total)
    bar_chart("histogram-equalisation.svg",
              "Histogram equalisation spreads a dark image over all levels",
              bins,
              [(BLUE, "share of pixels", [c / total for c in counts]),
               (ORANGE, "equalised level", equalised)],
              (0, 1.08), [0, 0.5, 1], "brightness bin")


def distribution_mapping():
    chart = Chart(640, 360, (-3, 3), (-0.05, 1.08),
                  "value", "cumulative probability",
                  [-3, -2, -1, 0, 1, 2, 3], [0, 0.5, 1],
                  "normalCDF, empiricalCDF and probit")
    chart.series(sampled(lambda x: 0.5 * math.erfc(-x / math.sqrt(2)), -3, 3, steps=240),
                 BLUE, "normalCDF")
    sample = [-1.8, -0.9, -0.4, -0.1, 0.2, 0.5, 0.9, 1.6]
    steps = [(-3, 0)]
    for i, value in enumerate(sample):
        steps.append((value, i / len(sample)))
        steps.append((value, (i + 1) / len(sample)))
    steps.append((3, 1))
    chart.series(steps, ORANGE, "empiricalCDF of 8 samples", dashed=True)
    chart.marker(1.96, 0.975, BLUE, "probit(0.975) = 1.96")
    chart.marker(0, 0.5, BLUE, "median")
    chart.save("distribution-mapping.svg")


def fitted_scaler():
    chart = Chart(640, 360, (60, 130), (-0.6, 1.9),
                  "new value", "MinMaxScaler fitted on 80...100",
                  [60, 80, 90, 100, 120], [0, 0.5, 1, 1.5],
                  "Fit once on training data, transform new data honestly")
    chart.series(sampled(lambda x: scale(x, 80, 100, 0, 1), 60, 130),
                 BLUE, "transform (extrapolates)")
    chart.series(sampled(lambda x: clamped_scale(x, 80, 100, 0, 1), 60, 130),
                 ORANGE, "clamped alternative", dashed=True)
    chart.marker(90, 0.5, BLUE, "90 → 0.5")
    chart.marker(110, 1.5, BLUE, "110 → 1.5 (above training range)")
    chart.annotation(90, -0.42, "training range 80...100")
    chart.save("fitted-scaler.svg")


def streaming_ema():
    signal = [10, 12, 11, 18, 20, 19, 26, 24, 30, 29, 35, 33]
    ema, value = [], None
    for item in signal:
        value = item if value is None else 0.4 * item + 0.6 * value
        ema.append(value)
    chart = Chart(640, 360, (0, 11), (0, 40),
                  "sample", "value",
                  [0, 3, 6, 9, 11], [0, 10, 20, 30, 40],
                  "Streaming: ExponentialMovingAverage follows, smoothed")
    chart.series(list(enumerate(signal)), AXIS, "raw stream", dashed=True)
    chart.series(list(enumerate(ema)), GREEN, "EMA alpha=0.4")
    for i, item in enumerate(signal):
        chart.marker(i, item, AXIS, "")
    chart.save("streaming-ema.svg")


def groups_columns():
    # Heatmap-style: two features on wildly different scales, before and
    # after per-column min-max. Colour intensity is the normalised value.
    rows = [[1, 1000], [2, 2000], [3, 3000], [4, 9000]]
    normalised = [[scale(r[0], 1, 4, 0, 1), scale(r[1], 1000, 9000, 0, 1)] for r in rows]
    width, height = 640, 360
    parts = [
        f"<svg xmlns='http://www.w3.org/2000/svg' width='{width}' height='{height}' "
        f"viewBox='0 0 {width} {height}' role='img' "
        "aria-label='per-column min-max normalisation heatmap'>",
        "<title>Per-column normalisation: each feature on its own scale</title>",
        f"<text x='{width / 2}' y='20' text-anchor='middle' font-size='14' "
        f"font-weight='600' fill='{AXIS}' {FONT}>"
        "Per-column min-max: age and income become comparable</text>",
    ]
    for block, (title, data, fmt) in enumerate((
            ("raw", rows, "{:g}"), ("zScore/minMax per column", normalised, "{:.2f}"))):
        x0 = 70 + block * 310
        parts.append(
            f"<text x='{x0 + 110}' y='48' text-anchor='middle' font-size='12' "
            f"fill='{AXIS}' {FONT}>{title}</text>"
            f"<text x='{x0 + 55}' y='68' text-anchor='middle' font-size='11' "
            f"fill='{AXIS}' {FONT}>age</text>"
            f"<text x='{x0 + 165}' y='68' text-anchor='middle' font-size='11' "
            f"fill='{AXIS}' {FONT}>income</text>")
        for r, row in enumerate(data):
            for c, cell in enumerate(row):
                intensity = normalised[r][c]
                parts.append(
                    f"<rect x='{x0 + c * 110}' y='{78 + r * 58}' width='104' height='52' "
                    f"rx='6' fill='{BLUE}' fill-opacity='{0.08 + 0.85 * intensity:.2f}'/>"
                    f"<text x='{x0 + c * 110 + 52}' y='{110 + r * 58}' text-anchor='middle' "
                    f"font-size='13' fill='{AXIS}' {FONT}>{fmt.format(cell)}</text>")
    parts.append(
        f"<text x='{width / 2}' y='{height - 10}' text-anchor='middle' font-size='12' "
        f"fill='{AXIS}' {FONT}>cell shade = normalised value in its column</text></svg>")
    path = os.path.join(OUT, "groups-columns.svg")
    with open(path, "w", encoding="utf-8") as handle:
        handle.write("\n".join(parts) + "\n")
    print("wrote", os.path.normpath(path))


def nan_policy():
    bar_chart("nan-policy.svg",
              "Missing values: ignore keeps the gap, impute fills it",
              ["0", "5", "missing", "10"],
              [(BLUE, "ignore", [0, 0.5, None, 1]),
               (ORANGE, "imputeMean", [0, 0.5, 0.5, 1]),
               (PURPLE, "propagate", [None, None, None, None])],
              (0, 1.15), [0, 0.5, 1], "minMaxNormalised([0, 5, nan, 10], nanPolicy:)")


def audio_levels():
    signal = [0.2, -0.5, 0.9, -0.3, 0.1, -0.7, 0.4, -0.2]
    peak = [v / 0.9 * 0.89 for v in signal]
    rms = math.sqrt(sum(v * v for v in signal) / len(signal))
    loud = [v / rms * 0.5 for v in signal]
    bar_chart("audio-levels.svg",
              "Audio levels: peak normalisation vs RMS (loudness)",
              [str(i + 1) for i in range(len(signal))],
              [(AXIS, "raw", signal),
               (BLUE, "peakNormalised 0.89", peak),
               (ORANGE, "rmsNormalised 0.5", loud)],
              (-1.25, 1.25), [-1, -0.5, 0, 0.5, 1], "sample")


def rank_quantile_shape():
    values = [1, 2, 3, 4, 100]
    ranks = [i / (len(values) - 1) for i in range(len(values))]
    # Inverse normal CDF at (rank - 0.5) / n, Acklam via statistics module.
    from statistics import NormalDist
    normal = [NormalDist().inv_cdf((i + 0.5) / len(values)) for i in range(len(values))]
    bar_chart("rank-quantile-shape.svg",
              "Ranks forget magnitudes: [1, 2, 3, 4, 100] reshaped",
              [str(v) for v in values],
              [(BLUE, "rankNormalised (uniform)", ranks),
               (PURPLE, "quantileNormalisedToNormal", normal)],
              (-1.6, 1.6), [-1, -0.5, 0, 0.5, 1], "original value")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    linear_vs_clamped()
    sigmoid_and_zscore()
    logarithmic_vs_linear()
    collections()
    soft_clamps()
    robust_outlier()
    power_transforms()
    configured_sigmoid()
    shaped_scales()
    wrapped_angle()
    softmax_temperature()
    histogram_equalisation()
    distribution_mapping()
    fitted_scaler()
    streaming_ema()
    groups_columns()
    nan_policy()
    audio_levels()
    rank_quantile_shape()
