# Proposed CI (owner to install)

Muse's GitHub app has no `workflows` permission, so these files are
proposals: copy them into `.github/workflows/` to activate.

**Status (2026-12-20): all of these are active.** The copies in
`.github/workflows/` are authoritative and have diverged (CI fixes in
#47, trigger/concurrency changes and the benchmark compile fix for
#49, Renovate version bumps). Edit those, not these.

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
- `docc-pages.yml` — build DocC and deploy to GitHub Pages
  (enable Pages with the GitHub Actions source first; see
  `docs/DOCC-HOSTING.md`).
- `api-stability.yml` — API index is committed and no public
  declaration was removed/changed vs `docs/api-baseline.txt`.
- `matrix.yml` — Linux Swift 6.0/6.2 containers plus macOS.
- `benchmarks-baseline.yml` — weekly benchmark compared against
  `docs/benchmarks/baseline.json` (smoke alarm until a CI-measured
  baseline replaces the locally measured one).
