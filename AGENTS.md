# AGENTS.md

Guidance for AI agents working in or with this repository.

## Using the library

- Read [docs/AGENT-GUIDE.md](docs/AGENT-GUIDE.md) for contracts and
  decision rules; grep [docs/API-INDEX.md](docs/API-INDEX.md) for
  exact signatures instead of guessing them.
- Nothing throws or traps: invalid input is `NaN` / all-`NaN` /
  `nil`. Constant data is all-`NaN` for spread-based methods, zero
  for norm methods. Population dispersion is the default.
- Choose memory strategy deliberately (allocating / in-place / fused
  / streaming) and check [docs/BENCHMARKS.md](docs/BENCHMARKS.md)
  before optimising; parallel engages at >= 16 384 elements.

## Changing the library

- Every public declaration needs a doc comment stating its contract
  for degenerate, empty, and non-finite inputs, plus tests pinning
  that contract. Assert floating-point results with accuracy unless
  exactness is the point.
- Regenerate generated docs after API or benchmark changes:
  `python3 tools/generate_api_index.py`,
  `python3 tools/generate_readme_charts.py`,
  `python3 tools/generate_benchmark_charts.py`,
  `python3 tools/generate_benchmark_docs.py`.
- Examples in docs/EXAMPLES.md must be asserted in
  `DocumentationExamplesTests.swift`.
- Verify on Linux as well as macOS: `swift build`, `swift test`
  (Swift 6.2 verified). The library has no dependencies; keep it so.
- Every pull request description includes proof of a test run
  (environment, commands, results).
