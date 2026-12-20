#!/usr/bin/env python3
"""Generate docs/API-INDEX.md: every public declaration, from source.

Agents (and humans) can grep this file instead of guessing signatures.
Regenerate after any API change:

    python3 tools/generate_api_index.py
"""
import glob, os, re

ROOT = os.path.join(os.path.dirname(__file__), "..")
out = ["# API index\n",
       "Every public declaration in the library, generated from source "
       "by `tools/generate_api_index.py`. If it is not listed here, it "
       "is not public API. Contracts and guidance: "
       "[AGENT-GUIDE.md](AGENT-GUIDE.md). Examples: "
       "[EXAMPLES.md](EXAMPLES.md).\n"]

for path in sorted(glob.glob(os.path.join(ROOT, "Sources/SwiftNormalisation/*.swift"))):
    lines = open(path).read().splitlines()
    out.append(f"## {os.path.basename(path)}\n")
    i = 0
    while i < len(lines):
        line = lines[i].strip()
        if re.match(r"public (static |final |class )*(func|struct|enum|protocol|typealias|var|let|init)\b", line):
            decl = line
            # Join continuation lines until the opening brace / body.
            while decl.count("(") > decl.count(")") and i + 1 < len(lines):
                i += 1
                decl += " " + lines[i].strip()
            decl = re.sub(r"\s*\{\s*$", "", decl)
            decl = re.sub(r"\s+", " ", decl)
            out.append(f"- `{decl}`  \n  `{os.path.relpath(path, ROOT)}:{i + 1}`")
        i += 1
    out.append("")

open(os.path.join(ROOT, "docs/API-INDEX.md"), "w").write("\n".join(out))
print("docs/API-INDEX.md")
