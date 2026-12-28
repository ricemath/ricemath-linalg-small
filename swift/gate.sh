#!/usr/bin/env bash
# Swift package gate: builds the C library and the package, runs the tests and the example of the page.
set -euo pipefail
HERE="${BASH_SOURCE[0]%/*}"
[ "$HERE" != "${BASH_SOURCE[0]}" ] || HERE=.
cd "$HERE/.."
command -v swift >/dev/null 2>&1 || { echo "SKIPPED: Swift: swift is not installed, nothing was tested"; exit 0; }
cargo build --release --offline --locked -p ricemath-linalg-small-capi
NATIVE="$PWD/target/release/libricemath_linalg_small_capi.so"
[ -f "$NATIVE" ] || { echo "ERROR: $NATIVE was not built"; exit 1; }
# The replay data is the committed files tests/fixtures/values.tsv and spaces.tsv, as in the Java step.
# No command of the Java step writes data, so there is nothing to generate here.
OUT="$PWD/target/swift"
mkdir -p "$OUT"
FLAGS=(--package-path swift --scratch-path "$OUT"
  -Xlinker -L -Xlinker "$PWD/target/release" -Xlinker -rpath -Xlinker "$PWD/target/release"
  -Xswiftc -warnings-as-errors)
swift build "${FLAGS[@]}" --build-tests
LOG=$(swift test "${FLAGS[@]}" 2>&1) || { echo "$LOG"; echo "ERROR: swift test failed"; exit 1; }
echo "$LOG"
COUNT=$(echo "$LOG" | sed -n 's/.*Executed \([0-9][0-9]*\) tests\?, with 0 failures.*/\1/p' | tail -1)
[ -n "$COUNT" ] && [ "$COUNT" -gt 0 ] || { echo "ERROR: no executed XCTest test"; exit 1; }
if echo "$LOG" | grep -Eq 'tests? skipped|XCTSkip'; then echo "ERROR: a test was not run"; exit 1; fi
echo "Swift: $COUNT tests executed"
# The example of the page is the program swift/Sources/RiceMathLinalgSmallExample/main.swift; run it and compare.
mkdir -p "$OUT/page"
awk '/^## Example/{f=1} f&&/^```swift$/{c=1;next} c&&/^```$/{exit} c' swift/README.md > "$OUT/page/Example.swift"
awk '/^## Example/{f=1} f&&/^```text$/{c=1;next} c&&/^```$/{exit} c' swift/README.md > "$OUT/page/expected.txt"
[ -s "$OUT/page/Example.swift" ] && [ -s "$OUT/page/expected.txt" ] || { echo "ERROR: the page has no complete example"; exit 1; }
diff -u "$OUT/page/Example.swift" swift/Sources/RiceMathLinalgSmallExample/main.swift \
  || { echo "ERROR: the example of the page is not the example program"; exit 1; }
"$(swift build "${FLAGS[@]}" --show-bin-path)/RiceMathLinalgSmallExample" > "$OUT/page/actual.txt"
diff -u "$OUT/page/expected.txt" "$OUT/page/actual.txt" || { echo "ERROR: the output of the page example differs"; exit 1; }
echo "Swift: tests and page example passed"
