# Contributing

Thanks for helping. This library is small, dependency-free, and
contract-obsessed: every method defines what happens for degenerate
ranges, infinities and `NaN`, and tests pin those contracts.

## Setup

```sh
swift build
swift test
```

Swift 6.2 on Linux (Ubuntu 24.04) and current Xcode on macOS are the
reference toolchains. The library itself has no dependencies; the
snapshot-testing package is test-only.

## Before you open a PR

- Add or update tests for any behaviour change, including the awkward
  inputs (empty, constant, non-finite, degenerate ranges).
- Regenerate generated docs if you touched public API or formulas:
  `python3 tools/generate_api_index.py`,
  `python3 tools/generate_readme_charts.py`.
- If you changed public API, run the stability check and update the
  baseline only for intentional changes:
  `python3 tools/check_api_stability.py` (see `docs/API-STABILITY.md`).
- Update `CHANGELOG.md` under **Unreleased**.
- Paste proof of a test run (command + result) into the PR
  description.

## Style

- Match the existing naming: British spelling (`Normalisation`,
  `normalised`), explicit argument labels, `Double` first with
  `Float`-suffixed native variants where they exist.
- No silent clamping, no invented values: invalid input follows the
  documented contract (usually `NaN`), never a trap.
- Keep the hot paths allocation-aware; if you add a collection
  method, consider in-place/parallel variants and a benchmark row.

## Reporting bugs

Use the bug report template and include a minimal snippet with the
actual vs expected result. For performance regressions, attach
benchmark output (`tools/benchmark/main.swift --json`) and your
machine/toolchain.
