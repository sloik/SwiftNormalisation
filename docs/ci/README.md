# Proposed CI (owner to install)

Muse's GitHub app has no `workflows` permission, so these files are
proposals: copy them into `.github/workflows/` to activate.

- `linux.yml` — build + test on Ubuntu (Swift 6.2 container), the
  Linux counterpart of the macOS job. Verified locally on
  Ubuntu 24.04 / Swift 6.2.
- `benchmarks.yml` — weekly + manual benchmark run, uploads
  `results.json` as an artefact; compare against
  `docs/benchmarks/results.json` to spot regressions (runner noise:
  treat <20% moves as noise).
- `coverage.yml` — `swift test --enable-code-coverage` on Linux and
  an `llvm-cov` summary; optionally upload to Codecov for the badge
  (needs a `CODECOV_TOKEN` secret).
