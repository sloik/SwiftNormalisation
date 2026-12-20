# API stability

The public API surface is pinned in `docs/api-baseline.txt` — every
public declaration signature, generated from
[API-INDEX.md](API-INDEX.md), which is generated from source.

```sh
python3 tools/generate_api_index.py     # refresh the index from source
python3 tools/check_api_stability.py    # fail on removed/changed API
```

Rules:

- **Additions** pass and are listed. They belong in a minor release.
- **Removals or signature changes** fail. They are breaking: they
  need a major version bump, a changelog entry saying so, and a
  deliberate baseline update in the same PR:
  `python3 tools/check_api_stability.py --update`.
- Behaviour changes with unchanged signatures are not caught here;
  the contract tests are the guard for those.

The proposed CI job is `docs/ci/api-stability.yml` (copy into
`.github/workflows/` to activate). On macOS, `swift-api-digester`
can go deeper (ABI-level); the signature baseline is the portable
check that also runs on Linux.
