#!/bin/sh
# Line coverage for the library target (Linux/macOS, Swift 6).
set -eu
swift test --enable-code-coverage
BIN=$(swift build --show-bin-path)
PROF="$BIN/codecov/default.profdata"
# Test product name differs by build system: SwiftNormalisationPackageTests
# (native, Swift <= 6.3) or SwiftNormalisationTests (swiftbuild, 6.4+).
TESTS=$(find "$BIN" -maxdepth 1 -name 'SwiftNormalisation*Tests.xctest' | head -1)
if [ -z "$TESTS" ]; then
    echo "coverage.sh: no test product in $BIN" >&2
    exit 1
fi
if [ -d "$TESTS" ]; then
    # macOS: the test product is a bundle; llvm-cov needs its executable.
    TESTS=$(find "$TESTS/Contents/MacOS" -type f | head -1)
fi
# The library is a dynamic product; include it so its code is counted
# whether it is linked statically into the tests or loaded at run time.
OBJECTS=""
for lib in "$BIN/libSwiftNormalisation.dylib" "$BIN/libSwiftNormalisation.so"; do
    [ -f "$lib" ] && OBJECTS="$OBJECTS -object $lib"
done
if command -v xcrun >/dev/null 2>&1; then
    LLVM_COV="xcrun llvm-cov"
else
    LLVM_COV="llvm-cov"
fi
# shellcheck disable=SC2086
$LLVM_COV report "$TESTS" $OBJECTS -instr-profile="$PROF" \
    -ignore-filename-regex='Tests|\.build'
