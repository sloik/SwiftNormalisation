#!/bin/sh
# Line coverage for the library target (Linux/macOS, Swift 6).
set -eu
swift test --enable-code-coverage
BIN=$(swift build --show-bin-path)
PROF="$BIN/codecov/default.profdata"
# Test product name varies by toolchain/build system: CI (swift:6.2,
# native) uses SwiftNormalisationPackageTests; local Swift 6.4.2 on macOS
# produced SwiftNormalisationTests.
TESTS=$(find "$BIN" -maxdepth 1 -name 'SwiftNormalisation*Tests.xctest' | head -1)
if [ -z "$TESTS" ]; then
    # Fallback: any executable test binary a few levels down.
    TESTS=$(find "$BIN" -maxdepth 3 -type f -perm -u+x \
        -name 'SwiftNormalisation*Tests*' | head -1)
fi
if [ -z "$TESTS" ]; then
    echo "coverage.sh: no test product in $BIN; contents:" >&2
    find "$BIN" -maxdepth 2 >&2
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
