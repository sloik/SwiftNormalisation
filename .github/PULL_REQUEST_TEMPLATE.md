## What

<!-- One or two sentences. Link the issue if there is one. -->

## Contract changes

<!-- New/changed behaviour, especially empty / constant / degenerate /
     non-finite inputs. "None" is a fine answer. -->

## Proof of test run

<!-- Paste command + result, e.g. `swift test` — N tests, 0 failures,
     plus platform and Swift version. -->

## Checklist

- [ ] Tests added/updated, including awkward inputs
- [ ] `docs/API-INDEX.md` regenerated if public API changed
      (`python3 tools/generate_api_index.py`)
- [ ] API stability check passes or baseline updated intentionally
      (`python3 tools/check_api_stability.py`)
- [ ] Charts regenerated if formulas changed
      (`python3 tools/generate_readme_charts.py`)
- [ ] `CHANGELOG.md` updated under Unreleased
