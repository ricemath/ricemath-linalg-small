#!/usr/bin/env bash
# Build the COBOL tests and the example, run them, and check the example output.
# Given the repository root, when this runs after the build of capi/, then the fixture replay,
# the error tests and the example pass. Needs cobc (GnuCOBOL 3 or later) and gcc.
set -euo pipefail
# Use the system compiler first: cobc needs the GMP headers that it ships with.
export PATH="/usr/bin:$PATH"
root="$(cd "$(dirname "$0")/../.." && pwd)"
out="$root/target/cobol"
mkdir -p "$out"
lib="$root/target/release/libricemath_linalg_small_capi.a"
test -f "$lib" || { echo "build capi/ first: $lib is missing"; exit 1; }

gcc -std=gnu99 -Wall -Wextra -Werror -I "$root/capi/include" -c "$root/cobol/src/rmcobol.c" -o "$out/rmcobol.o"
for program in "$root/cobol/test/fixtures.cob" "$root/cobol/test/errors.cob" "$root/cobol/test/spaces.cob" "$root/cobol/test/errors_spaces.cob" "$root/cobol/example/determinant.cob"; do
  name="$(basename "$program" .cob)"
  cobc -x -free -Wall -Werror -I "$root/cobol/copy" -o "$out/$name" "$program" "$out/rmcobol.o" "$lib" -ldl -lpthread -lm
done

"$out/fixtures" "$root/tests/fixtures/values.tsv"
"$out/errors"
"$out/spaces" "$root/tests/fixtures/spaces.tsv"
"$out/errors_spaces"
example="$("$out/determinant")"
test "$example" = "-2" || { echo "example output is '$example', expected -2"; exit 1; }
printf '%s\n' "$example"
