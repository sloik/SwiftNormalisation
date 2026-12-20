#!/bin/sh
# Line coverage for the library target (Linux/macOS, Swift 6).
set -eu
swift test --enable-code-coverage
BIN=$(swift build --show-bin-path)
PROF=$(find .build -name 'default.profdata' | head -1)
XCTEST=$(find "$BIN" -name '*PackageTests.xctest' -o -name '*PackageTests' -type f | head -1)
llvm-cov report "$XCTEST" -instr-profile="$PROF" -ignore-filename-regex='Tests|\.build'
