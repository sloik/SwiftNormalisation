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
