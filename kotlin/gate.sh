#!/usr/bin/env bash
# Kotlin package gate: builds the Java and Kotlin sources, runs the tests and the example of the page.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."
command -v kotlinc >/dev/null 2>&1 || { echo "SKIPPED: Kotlin: kotlinc is not installed, nothing was tested"; exit 0; }
for tool in javac java; do
  command -v "$tool" >/dev/null 2>&1 || { echo "ERROR: $tool is required for the Kotlin package"; exit 1; }
done
KOTLIN_LIB="$(dirname "$(readlink -f "$(command -v kotlinc)")")/../lib"
STDLIB="$KOTLIN_LIB/kotlin-stdlib.jar"
[ -f "$STDLIB" ] || { echo "ERROR: kotlin-stdlib.jar is not in $KOTLIN_LIB"; exit 1; }
cargo build --release --offline --locked -p ricemath-linalg-small-capi
NATIVE="$PWD/target/release/libricemath_linalg_small_capi.so"
[ -f "$NATIVE" ] || { echo "ERROR: $NATIVE was not built"; exit 1; }
# The replay data is the committed files tests/fixtures/values.tsv and spaces.tsv, as in the Java step.
# No command of the Java step writes data, so there is nothing to generate here.
OUT=target/kotlin
rm -rf "$OUT/java" "$OUT/classes" "$OUT/page"
mkdir -p "$OUT/java" "$OUT/classes" "$OUT/page"
javac --release 22 -Xlint:all -Werror -d "$OUT/java" java/src/main/java/com/ricemath/linalgsmall/*.java
kotlinc -Werror -jvm-target 22 -cp "$OUT/java" -d "$OUT/classes" \
  kotlin/src/main/kotlin/com/ricemath/linalgsmall/kotlin/*.kt kotlin/src/test/kotlin/*.kt
RUN_CP="$OUT/classes:$OUT/java:$STDLIB"
run() {
  java --enable-native-access=ALL-UNNAMED -Dricemath.linalg-small.lib="$NATIVE" -cp "$1" "${@:2}"
}
for test in coverage replay errors page; do
  echo "Kotlin test: $test"
  run "$RUN_CP" TestMainKt "$test"
done
kotlinc -Werror -jvm-target 22 -cp "$OUT/classes:$OUT/java" -d "$OUT/page/classes" "$OUT/page/Example.kt"
run "$OUT/page/classes:$RUN_CP" ExampleKt > "$OUT/page/actual.txt"
diff -u "$OUT/page/expected.txt" "$OUT/page/actual.txt" || { echo "ERROR: the output of the page example differs"; exit 1; }
echo "Kotlin: tests and page example passed"
