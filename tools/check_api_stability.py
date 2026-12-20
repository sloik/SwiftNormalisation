#!/usr/bin/env python3
"""API stability check: public declarations vs the committed baseline.

The baseline (`docs/api-baseline.txt`) is the sorted list of public
declaration signatures extracted from `docs/API-INDEX.md` (which is
generated from source by `tools/generate_api_index.py`).

    python3 tools/check_api_stability.py            # check
    python3 tools/check_api_stability.py --update   # accept current API

Removed or changed signatures fail the check: they are breaking
changes and need a major version bump plus a deliberate baseline
update. Pure additions pass but are reported.
"""
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(__file__), "..")
INDEX = os.path.join(ROOT, "docs", "API-INDEX.md")
BASELINE = os.path.join(ROOT, "docs", "api-baseline.txt")


def current_api():
    decls = []
    for line in open(INDEX):
        m = re.match(r"- `(public [^`]+)`", line.strip())
        if m:
            decls.append(re.sub(r"\s+", " ", m.group(1)).strip())
    return sorted(set(decls))


def main():
    current = current_api()
    if "--update" in sys.argv:
        with open(BASELINE, "w") as f:
            f.write("\n".join(current) + "\n")
        print(f"baseline updated: {len(current)} declarations")
        return 0
    if not os.path.exists(BASELINE):
        print("no baseline; run with --update to create docs/api-baseline.txt")
        return 1
    baseline = [l.rstrip("\n") for l in open(BASELINE) if l.strip()]
    removed = sorted(set(baseline) - set(current))
    added = sorted(set(current) - set(baseline))
    for decl in added:
        print(f"added:   {decl}")
    for decl in removed:
        print(f"REMOVED: {decl}")
    if removed:
        print(f"\n{len(removed)} declaration(s) removed/changed — "
              "breaking change. If intentional, bump the major "
              "version and run: python3 tools/check_api_stability.py --update")
        return 1
    print(f"API stable: {len(baseline)} baseline declarations intact, "
          f"{len(added)} added")
    return 0


if __name__ == "__main__":
    sys.exit(main())
