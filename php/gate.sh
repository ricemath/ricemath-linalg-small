#!/usr/bin/env bash
# Gate of the PHP package: generator check, build, syntax check, tests and the page example.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

command -v php >/dev/null 2>&1 || { echo "SKIPPED: PHP: php is not installed, nothing was tested"; exit 0; }
php -r 'exit(PHP_VERSION_ID >= 80200 ? 0 : 1);' || { echo "ERROR: PHP 8.2 or later is required, found $(php -r 'echo PHP_VERSION;')"; exit 1; }
php -r 'exit(extension_loaded("ffi") ? 0 : 1);' || { echo "ERROR: the PHP extension ffi is not loaded"; exit 1; }

python3 tools/gen_php.py --check
cargo build --release --offline --locked -p ricemath-linalg-small-capi

case "$(uname -s)" in
  Darwin) PHP_NATIVE="$PWD/target/release/libricemath_linalg_small_capi.dylib" ;;
  MINGW*|MSYS*|CYGWIN*) PHP_NATIVE="$PWD/target/release/ricemath_linalg_small_capi.dll" ;;
  *) PHP_NATIVE="$PWD/target/release/libricemath_linalg_small_capi.so" ;;
esac
[ -f "$PHP_NATIVE" ] || { echo "ERROR: the C library is not built: $PHP_NATIVE"; exit 1; }
export RICEMATH_LINALG_SMALL_LIB="$PHP_NATIVE"

# The replay data is tests/fixtures/*.tsv, the files that the Java step reads; no command writes it.
mkdir -p target/php
php -r 'json_decode(file_get_contents("php/composer.json"), false, 512, JSON_THROW_ON_ERROR);'
for file in php/src/*.php php/tests/*.php; do php -l "$file" >/dev/null; done

for test in coverage replay errors loader page; do
  echo "php test: $test"
  php -d ffi.enable=1 "php/tests/$test.php"
done

# The coverage test must fail and name a function that has no call and no reason.
sed 's/^int32_t rm_linalgsmall_rank(/int32_t rm_linalgsmall_new_function(rm_linalgsmall_matrix a);\n&/' \
  capi/include/ricemath_linalg_small.h > target/php/extra.h
if php -d ffi.enable=1 php/tests/coverage.php target/php/extra.h > target/php/extra.out 2>&1; then
  echo "ERROR: the coverage test accepted a function with no PHP call"
  exit 1
fi
grep -q "rm_linalgsmall_new_function" target/php/extra.out || { echo "ERROR: the coverage test did not name the function"; exit 1; }
echo "PHP: all checks passed"
