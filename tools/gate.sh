#!/usr/bin/env bash
# The gate: every check of the repository. Run from anywhere: nice -n 10 tools/gate.sh
# Offline on purpose: nothing here may reach the network. The last line of a green run is
# "GATE GREEN".
set -euo pipefail
export PATH="$HOME/.local/rlang/bin:$HOME/.local/bin:$HOME/.cargo/bin:$PATH"
cd "$(dirname "$0")/.."
# One check at the start: each missing tool is named in one list, and the run ends with exit code 1.
# Usage: require_tools NAME...   (tools/gate.sh --require-tools NAME... runs only this check)
require_tools() {
  local missing="" t
  for t in "$@"; do
    command -v "$t" >/dev/null 2>&1 || missing="$missing $t"
  done
  for t in $missing; do echo "MISSING TOOL: $t"; done
  [ -z "$missing" ] || return 1
}
if [ "${1:-}" = "--require-tools" ]; then shift; require_tools "$@"; exit $?; fi
GATE_PATH_EXTRA="$HOME/.local/go/bin:$HOME/.local/bin:$HOME/go/bin:$HOME/perl5/bin:${RICEMATH_JS_TOOLS:-$HOME/.local/share/ricemath-js-tools}/node_modules/.bin"
GATE_TOOLS="python3 cargo rustc rustup gcc g++ cc pkg-config clang-tidy cppcheck node tsc eslint prettier javac java javadoc jar dotnet go gofumpt goimports staticcheck golangci-lint ruff mypy R Rscript gfortran fpm cobc perl podchecker perlcritic perltidy prove octave mkoctfile mh_style mh_lint mh_metric x86_64-w64-mingw32-gcc wine"
export PATH="$PATH:$GATE_PATH_EXTRA"
# shellcheck disable=SC2086
require_tools $GATE_TOOLS || { echo "gate: stopped in its first seconds; install the tools above"; exit 1; }
export PERL5LIB="$HOME/perl5/lib/perl5${PERL5LIB:+:$PERL5LIB}"
for m in FFI::Platypus=2.00 Test2::V0; do
  perl -M"$m" -e1 2>/dev/null || { echo "MISSING TOOL: perl module $m"; exit 1; }
done
Rscript --vanilla -e 'if (!requireNamespace("testthat", quietly = TRUE)) quit(status = 1)' 2>/dev/null || { echo "MISSING TOOL: R package testthat"; exit 1; }
# A review names the base commit of the change: the steps of the languages that the change does not
# touch are left out first. When a step of this shorter gate fails, the whole gate decides.
if [ "$#" -eq 0 ] && [ -n "${SKYBUILD_REVIEW_BASE:-}" ]; then
  mkdir -p target
  if python3 -I tools/gate_scope.py target/gate-scoped.sh; then
    SCOPED=$(cat target/gate-scoped.sh)
    if env -u SKYBUILD_REVIEW_BASE bash -c "$SCOPED" "$PWD/tools/gate.sh"; then exit 0; fi
    printf '\n== A step of the shorter gate failed: the whole gate runs now\n'
  fi
  unset SKYBUILD_REVIEW_BASE
fi
export CARGO_NET_OFFLINE=true
J="-j 2"

step() { printf '\n== %s\n' "$*"; }

python3 -I tools/parts.py --write
python3 -I tools/parts.py --check
python3 -I tools/bibliography.py --write
step "vendored number crate matches its SNAPSHOT"
python3 -I tools/check_core_snapshot.py --self-test
python3 -I tools/check_core_snapshot.py

step "fixtures match tests/fixtures/MANIFEST (standard-library check)"
python3 -I tools/check_fixtures.py

step "examples page: each example runs and its output equals the page"
python3 -I tools/check_examples.py --self-test
mkdir -p target/examples-out
for ex in daily_circuit_currents daily_system_stability daily_recipe_rank; do
  cargo run --offline --locked $J --quiet --example "$ex" > "target/examples-out/$ex.txt"
done
python3 -I tools/check_examples.py target/examples-out

step "install texts stay true after release"
python3 -I tools/check_install_texts.py --self-test
python3 -I tools/check_install_texts.py

step "language pages name every function"
python3 -I tools/check_pages.py --self-test
python3 -I tools/check_pages.py

step "each language folder has each function of the C header"
python3 -I tools/check_language_functions.py --self-test
# No folder is open now: the 18 functions of the part-two group are in every language folder,
# so an absent function anywhere stops the gate. To list a folder that still lacks functions
# without failing, add --open=LANG,LANG.
python3 -I tools/check_language_functions.py

step "bibliography register and generated files"
python3 -I tools/bibliography.py --check

step "third-party licence texts in NOTICE"
python3 -I tools/third_party_notices.py --check

step "generated C header"
python3 -I tools/gen_capi.py --check

step "cargo fmt --check"
cargo fmt --all --check

step "cargo clippy -D warnings"
cargo clippy --offline --locked $J --workspace --all-targets -- -D warnings

step "minimum Rust version check"
MSRV=$(sed -n 's/^rust-version = "\(.*\)"/\1/p' Cargo.toml | head -1)
if command -v rustup >/dev/null 2>&1 && rustup run "$MSRV" rustc --version >/dev/null 2>&1; then
  RUSTUP_TOOLCHAIN="$MSRV" CARGO_TARGET_DIR=target/msrv \
    cargo check --offline --locked --release --workspace --lib
elif [ "${CI:-}" = true ]; then
  echo "ERROR: Rust $MSRV toolchain is not installed"
  exit 1
else
  echo "MISSING TOOL: Rust $MSRV toolchain"
  exit 1
fi

have() { command -v "$1" >/dev/null 2>&1 || { echo "MISSING TOOL: $1"; exit 1; }; }
step "lint standard v1"
python3 -I tools/lint/check_lints.py
python3 -I tools/lint/check_lints.py --self-test
step "C lint v1"
C_INC="-I capi/include"; C_HEADERS="capi/include/*.h"; C_FILES=$(find capi -name '*.c' 2>/dev/null | sort || true)
if [ -z "$C_FILES" ]; then echo "C lint: this repository has no C files"
elif have gcc; then
  W="-Wall -Wextra -Wpedantic -Werror"
  cargo build --offline --locked $J --release --manifest-path capi/Cargo.toml
  gcc -std=c99 $W $C_INC capi/tests/smoke.c target/release/libricemath_linalg_small_capi.a -ldl -lpthread -lm -o target/release/capi-smoke
  target/release/capi-smoke | python3 -I tools/gen_capi.py --check-example
  for f in $C_FILES; do gcc -std=c99 $W -Wconversion -Wsign-conversion -Wshadow -Wstrict-prototypes -Wmissing-prototypes -Wcast-qual -Wcast-align -Wformat=2 -Wundef -Wnull-dereference -Wdouble-promotion -Wvla -fanalyzer $C_INC -c "$f" -o /dev/null; done
  for h in $C_HEADERS; do echo "#include \"$h\"" | gcc -std=c11 $W -fsyntax-only -I . -x c -; echo "#include \"$h\"" | g++ -std=c++11 $W -fsyntax-only -I . -x c++ -; done
  if [ -f capi/tests/smoke.c ]; then gcc -std=c99 -g -fsanitize=address,undefined -fno-sanitize-recover=all $C_INC capi/tests/smoke.c target/release/lib*_capi.a -ldl -lpthread -lm -o target/release/lint-asan; target/release/lint-asan > /dev/null; fi
  if have clang-tidy; then clang-tidy --config-file=tools/lint/clang-tidy.yaml --quiet $C_FILES -- -std=c99 $C_INC; fi
  if have cppcheck; then cppcheck --enable=warning,style,performance,portability --error-exitcode=1 --inline-suppr --std=c99 --quiet $C_INC $C_FILES; fi
fi
step "basics: small rules, parts list and pkg-config file"
python3 -I tools/check_basics.py --self-test
python3 -I tools/check_basics.py
if have pkg-config && have gcc; then
  cargo build --offline --locked $J --release -p ricemath-linalg-small-capi
  BASICS_TMP=$(mktemp -d)
  python3 -I tools/make_sbom.py ricemath-linalg-small-capi "$BASICS_TMP/capi.cdx.json"
  mkdir -p "$BASICS_TMP/pkg/include" "$BASICS_TMP/pkg/lib"
  cp capi/include/*.h "$BASICS_TMP/pkg/include/"
  cp target/release/libricemath_linalg_small_capi.so "$BASICS_TMP/pkg/lib/"
  python3 -I tools/c_pkg_config.py "$BASICS_TMP/pkg" ricemath_linalg_small_capi
  # shellcheck disable=SC2046
  PKG_CONFIG_PATH="$BASICS_TMP/pkg/lib/pkgconfig" gcc -std=c99 capi/tests/smoke.c $(PKG_CONFIG_PATH="$BASICS_TMP/pkg/lib/pkgconfig" pkg-config --cflags --libs ricemath_linalg_small_capi) -o "$BASICS_TMP/smoke"
  LD_LIBRARY_PATH="$BASICS_TMP/pkg/lib" "$BASICS_TMP/smoke" > /dev/null
  unlink "$BASICS_TMP/smoke"
fi
step "wasm package build, types and Node fixtures"
(
# Test the fresh build, then restore the packaged bytes on success or failure.
WASM_BACKUP=$(mktemp)
cp wasm/js/linalg_small.wasm "$WASM_BACKUP"
trap 'cp "$WASM_BACKUP" wasm/js/linalg_small.wasm; unlink "$WASM_BACKUP"' EXIT
cargo build --offline --locked $J --release -p ricemath-linalg-small-wasm --target wasm32-unknown-unknown
cp target/wasm32-unknown-unknown/release/ricemath_linalg_small_wasm.wasm wasm/js/linalg_small.wasm
tsc -p tools/lint/tsconfig.lint.json
tsc --noEmit --strict --allowJs --checkJs --target es2022 --module nodenext --moduleResolution nodenext wasm/tests/types.ts
node --test wasm/tests/*.mjs
)

step "JavaScript lint v1"
JS_FILES=$(find wasm js tools \( -name '*.js' -o -name '*.mjs' \) 2>/dev/null | sort || true)
if [ -z "$JS_FILES" ]; then echo "JavaScript lint: this repository has no JavaScript files"; fi
for f in $JS_FILES; do if have node; then node --check "$f"; fi; done
if [ -n "$(find wasm/js -name '*.js' 2>/dev/null || true)" ] && have tsc; then tsc -p tools/lint/tsconfig.lint.json; fi
step "Java 22 binding, fixtures, loader and documentation"
for tool in javac java javadoc jar; do
  command -v "$tool" >/dev/null 2>&1 || { echo "ERROR: $tool is required for the Java binding"; exit 1; }
done
cargo build --offline --locked $J --release -p ricemath-linalg-small-capi
mkdir -p target/java/classes target/java/tests
javac --release 22 -Xlint:all -Werror -d target/java/classes java/src/main/java/com/ricemath/linalgsmall/*.java
javac --release 22 -Xlint:all -Werror -cp target/java/classes -d target/java/tests java/src/test/java/com/ricemath/linalgsmall/*.java
case "$(uname -s)" in
  Darwin) JAVA_NATIVE="$PWD/target/release/libricemath_linalg_small_capi.dylib" ;;
  MINGW*|MSYS*|CYGWIN*) JAVA_NATIVE="$PWD/target/release/ricemath_linalg_small_capi.dll" ;;
  *) JAVA_NATIVE="$PWD/target/release/libricemath_linalg_small_capi.so" ;;
esac
JAVA_CP="target/java/classes:target/java/tests"
case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) JAVA_CP="target/java/classes;target/java/tests" ;; esac
java --enable-native-access=ALL-UNNAMED -Dricemath.linalg-small.lib="$JAVA_NATIVE" -cp "$JAVA_CP" com.ricemath.linalgsmall.BindingTest
java --enable-native-access=ALL-UNNAMED -Dricemath.linalg-small.lib="$JAVA_NATIVE" -cp "$JAVA_CP" com.ricemath.linalgsmall.LoaderTest
java -cp "$JAVA_CP" com.ricemath.linalgsmall.PomTest
case "$(uname -s)" in
  Darwin) JAVA_OS=macos ;;
  MINGW*|MSYS*|CYGWIN*) JAVA_OS=windows ;;
  Linux) JAVA_OS=linux ;;
  *) echo "ERROR: unsupported Java platform"; exit 1 ;;
esac
case "$(uname -m)" in
  x86_64|amd64) JAVA_ARCH=x86_64 ;;
  aarch64|arm64) JAVA_ARCH=aarch64 ;;
  *) echo "ERROR: unsupported Java architecture"; exit 1 ;;
esac
JAVA_STAGE=$(mktemp -d "$PWD/target/java/jar.XXXXXXXX")
mkdir -p "$JAVA_STAGE/native/$JAVA_OS-$JAVA_ARCH" "$JAVA_STAGE/META-INF"
cp "$JAVA_NATIVE" "$JAVA_STAGE/native/$JAVA_OS-$JAVA_ARCH/"
cp LICENSE-MIT LICENSE-APACHE NOTICE "$JAVA_STAGE/META-INF/"
jar --create --file target/java/linalg-small.jar -C target/java/classes . -C "$JAVA_STAGE" .
JAVA_JAR_CP="target/java/linalg-small.jar:target/java/tests"
case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) JAVA_JAR_CP="target/java/linalg-small.jar;target/java/tests" ;; esac
env -u RICEMATH_LINALG_SMALL_LIB -u JAVA_TOOL_OPTIONS -u JDK_JAVA_OPTIONS -u _JAVA_OPTIONS \
  -u LD_LIBRARY_PATH -u DYLD_LIBRARY_PATH \
  java --enable-native-access=ALL-UNNAMED -cp "$JAVA_JAR_CP" com.ricemath.linalgsmall.BindingTest
javadoc --release 22 -Xdoclint:all -Werror -quiet -d target/java/javadoc java/src/main/java/com/ricemath/linalgsmall/*.java

step "C# binding, format, fixtures and page"
command -v dotnet >/dev/null 2>&1 || { echo "ERROR: dotnet is required for the C# binding"; exit 1; }
cargo build --offline --locked $J --release -p ricemath-linalg-small-capi
mkdir -p target/csharp/nosource
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1 DOTNET_SKIP_FIRST_TIME_EXPERIENCE=1
CS_SOURCES="-p:RestoreSources=$PWD/target/csharp/nosource"
dotnet build csharp/tests/RiceMath.LinalgSmall.Tests.csproj -c Release "$CS_SOURCES" -nologo -v quiet
dotnet format csharp/tests/RiceMath.LinalgSmall.Tests.csproj --verify-no-changes --no-restore
dotnet format csharp/src/RiceMath.LinalgSmall.csproj --verify-no-changes --no-restore
case "$(uname -s)" in
  Darwin) CS_NATIVE="$PWD/target/release/libricemath_linalg_small_capi.dylib" ;;
  MINGW*|MSYS*|CYGWIN*) CS_NATIVE="$PWD/target/release/ricemath_linalg_small_capi.dll" ;;
  *) CS_NATIVE="$PWD/target/release/libricemath_linalg_small_capi.so" ;;
esac
RICEMATH_LINALG_SMALL_LIB="$CS_NATIVE" dotnet target/csharp/bin/RiceMath.LinalgSmall.Tests/Release/net10.0/RiceMath.LinalgSmall.Tests.dll

step "C# NuGet package for this platform, replay from the local folder"
bash csharp/pack.sh

step "Python wheel and fixture replay"
cp LICENSE-MIT LICENSE-APACHE NOTICE python/
python3 -I python/build_backend.py target/python-wheel
python3 -I python/tests/check_wheel.py
python3 -I tools/check_notice_copies.py target/python-wheel/*.whl

step "R package build, fixture replay and examples"
have R
have Rscript
Rscript --vanilla -e 'if (!requireNamespace("testthat", quietly = TRUE)) stop("testthat is required")'
R_INCLUDE=$(Rscript --vanilla -e 'cat(R.home("include"))')
if have gcc; then
  gcc -std=c99 -Wall -Wextra -Wpedantic -Werror -Wconversion -Wsign-conversion -Wshadow -Wstrict-prototypes -Wmissing-prototypes -Wcast-qual -Wcast-align -Wformat=2 -Wundef -Wnull-dereference -Wdouble-promotion -Wvla -fanalyzer -I capi/include -isystem "$R_INCLUDE" -fsyntax-only r/src/linalg.c
fi
if have clang-tidy; then
  clang-tidy --config-file=tools/lint/clang-tidy.yaml --quiet r/src/linalg.c -- -std=c99 -I capi/include -isystem "$R_INCLUDE"
fi
mkdir -p target/r-library
R CMD INSTALL --preclean --clean --library=target/r-library r
RICEMATH_FIXTURES="$PWD/tests/fixtures/values.tsv" R_LIBS="$PWD/target/r-library" \
  Rscript --vanilla -e 'library(rmathlinalgsmall); testthat::test_dir("r/tests/testthat", reporter = "summary", stop_on_failure = TRUE); options(warn = 2); example("linalg", package = "rmathlinalgsmall", character.only = TRUE, ask = FALSE)'

R_LIBS="$PWD/target/r-library" Rscript --vanilla r/tests/check-page.R

step "Fortran binding, fixture replay and example"
have gfortran
have fpm
cargo build --offline --locked $J --release --manifest-path capi/Cargo.toml
(
  cd fortran
  FORTRAN_LINK="-L$PWD/../target/release -Wl,-rpath,$PWD/../target/release"
  FORTRAN_FLAGS="-std=f2008 -Wall -Wextra -Werror -fcheck=all"
  fpm test --compiler gfortran --flag "$FORTRAN_FLAGS" --link-flag "$FORTRAN_LINK"
  fpm run --example determinant --compiler gfortran --flag "$FORTRAN_FLAGS" --link-flag "$FORTRAN_LINK" \
    --runner "$PWD/test/check-example.sh"
)

step "COBOL binding, fixture replay, error tests and example"
have cobc
have gcc
cobc_major=$(cobc --version | sed -n '1s/.* \([0-9][0-9]*\)\..*/\1/p')
test "${cobc_major:-0}" -ge 3 || { echo "cobc must be GnuCOBOL 3 or later"; exit 1; }
cargo build --offline --locked $J --release --manifest-path capi/Cargo.toml
bash cobol/test/run.sh

step "Python lint v1"
if have ruff; then ruff check --config tools/lint/ruff-baseline.toml $(find tools tests -name '*.py' | sort); fi
if have ruff; then ruff check --config tools/lint/ruff.toml python; fi
if have mypy; then mypy --strict --python-version 3.10 python/pyrmathlinalgsmall python/build_backend.py; fi
step "shell lint v1"
for f in $(find tools -name '*.sh' | sort); do bash -n "$f"; done

step "cargo test"
cargo test --offline --locked $J --workspace

step "crate package: unpack it outside the repository and test it with no python3, node or git"
# The tests that read repository files are left out of the package (include in Cargo.toml);
# they run in the steps above. Here the package runs alone, as a user gets it.
# The shared number crate is not on the registry yet, and cargo package ignores [patch]: give the
# checked copy on the command line (no file is written) until version 0.1.3 is published.
PKG_PATCH="patch.crates-io.ricemath-core.path=\"$PWD/vendor/generated/num-core\""
cargo package --no-verify --allow-dirty --offline --config "$PKG_PATCH"
PKG_CRATES=(target/package/ricemath-linalg-small-*.crate)
if [ "${#PKG_CRATES[@]}" -ne 1 ] || [ ! -f "${PKG_CRATES[0]}" ]; then echo "FAILED: expected exactly one .crate file"; exit 1; fi
PKG_ROOT=$PWD
PKG_TMP=$(mktemp -d "${TMPDIR:-/tmp}/linalg-package.XXXXXXXX")
PKG_BIN="$PKG_TMP/bin"
mkdir -p "$PKG_BIN" "$PKG_TMP/unpacked"
for t in cargo rustc cc gcc ld as ar; do
  if p=$(command -v "$t" 2>/dev/null); then ln -s "$p" "$PKG_BIN/$t"; fi
done
for t in python3 node git; do
  printf '#!/bin/sh\necho "%s is not available in the package test" >&2\nexit 127\n' "$t" > "$PKG_BIN/$t"
  chmod +x "$PKG_BIN/$t"
done
PKG_PY=$(command -v python3)
"$PKG_PY" -I -c 'import sys, tarfile; tarfile.open(sys.argv[1]).extractall(sys.argv[2], filter="data")' "${PKG_CRATES[0]}" "$PKG_TMP/unpacked"
PKG_DIRS=("$PKG_TMP"/unpacked/ricemath-linalg-small-*)
PKG_LOG="$PKG_TMP/test.log"
# A run-local TMPDIR under target/ is inside the repository workspace: make the unpacked crate its own root.
printf '\n[workspace]\n' >> "${PKG_DIRS[0]}/Cargo.toml"
if ! (cd "${PKG_DIRS[0]}" && env PATH="$PKG_BIN" HOME="$HOME" CARGO_HOME="${CARGO_HOME:-$HOME/.cargo}" RUSTUP_HOME="${RUSTUP_HOME:-$HOME/.rustup}" CARGO_TARGET_DIR="$PKG_ROOT/target/package-test" CARGO_NET_OFFLINE=true cargo test --offline --config "$PKG_PATCH" >"$PKG_LOG" 2>&1); then
  cat "$PKG_LOG"; rm -rf "$PKG_TMP"; echo "FAILED: tests of the unpacked package"; exit 1
fi
PKG_SUM=$("$PKG_PY" -I -c 'import re, sys; print(sum(int(n) for n in re.findall(r"test result: ok\. (\d+) passed", open(sys.argv[1]).read())))' "$PKG_LOG")
rm -rf "$PKG_TMP"
echo "package tests passed: $PKG_SUM"
if [ "$PKG_SUM" -eq 0 ]; then echo "FAILED: the unpacked package ran 0 tests"; exit 1; fi

step "validation report: the example writes target/validation-report.json and it equals docs/validation-report.json"
cargo run --offline --locked $J --quiet --example validation_report -- target/validation-report.json
cmp docs/validation-report.json target/validation-report.json

step "specs: every public function has a spec file"
python3 -I tools/check_specs.py

step "user text: no plan rows, task names or private file names on user pages"
python3 -I tools/check_user_text.py --self-test
python3 -I tools/check_user_text.py

step "cargo test --no-default-features (no_std mode on the host)"
cargo test --offline --locked $J --no-default-features

step "cargo doc, warnings are errors"
RUSTDOCFLAGS="-D warnings" cargo doc --offline --locked $J --workspace --no-deps

step "no_std build for a microcontroller target (thumbv7em-none-eabihf)"
if rustup target list --installed 2>/dev/null | grep -qx thumbv7em-none-eabihf; then
  cargo build --offline --locked $J --no-default-features --target thumbv7em-none-eabihf
else
  echo "MISSING TOOL: rust target thumbv7em-none-eabihf"
  exit 1
fi

export PATH="$PATH:$HOME/.local/go/bin:$HOME/.local/bin:$HOME/go/bin"
export GOTOOLCHAIN=local GOPROXY=off GOWORK=off GOFLAGS=

have_go() {
  command -v go >/dev/null 2>&1 || {
    echo "MISSING TOOL: go ($1)"
    exit 1
  }
}

step "Go: build, vet, standard library only (go/)"
if have_go "build, vet, standard library only (go/)"; then
  test ! -e go/go.sum
  ! grep -q '^require' go/go.mod
  (cd go && go build ./... && go vet ./...)
fi

step "Go: gofumpt -l and goimports -l print nothing"
if have_go "gofumpt -l and goimports -l print nothing"; then
  for tool in gofumpt goimports; do
    if have "$tool"; then
      out=$("$tool" -l go)
      if [ -n "$out" ]; then
        printf '%s\n' "$out"
        exit 1
      fi
    fi
  done
fi

step "Go: staticcheck and golangci-lint"
if have_go "staticcheck and golangci-lint"; then
  if have staticcheck; then (cd go && staticcheck ./...); fi
  if have golangci-lint; then (cd go && golangci-lint run ./...); fi
fi

step "Go: tests with the race detector, benchmarks once"
if have_go "tests with the race detector, benchmarks once"; then
  if command -v cc >/dev/null 2>&1; then
    (cd go && CGO_ENABLED=1 go test -race -count=1 ./... && CGO_ENABLED=1 go test -run '^$' -bench . -benchtime 1x ./...)
  else
    echo "MISSING TOOL: cc (Go race detector and cgo package)"
    exit 1
  fi
fi

step "Go: cross builds linux/arm64 darwin/arm64 windows/amd64 js/wasm, big-endian linux/s390x"
if have_go "cross builds linux/arm64 darwin/arm64 windows/amd64 js/wasm, big-endian linux/s390x"; then
  for pair in linux/arm64 darwin/arm64 windows/amd64 js/wasm linux/s390x; do
    (cd go && CGO_ENABLED=0 GOOS=${pair%/*} GOARCH=${pair#*/} go build ./...)
  done
  (cd go && CGO_ENABLED=0 GOOS=linux GOARCH=s390x go vet ./...)
fi

[ ! -d "$HOME/.local/opt/gnatcheck/gate-bin" ] || PATH="$PATH:$HOME/.local/opt/gnatcheck/gate-bin"

require_tool() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "gate: required tool is missing: $1"
    exit 1
  }
}

ADA_OBJ="$PWD/target/ada"
ADA_X="-XRICEMATH_ADA_OBJ=$ADA_OBJ"
ADA_TESTS=ada/tests/ricemath_linalg_small_tests.gpr

step "Ada: required tools (gnat gprbuild gnatformat gnatcheck gnatprove aunit)"
for tool in gnat gprbuild gnatformat gnatcheck gnatprove; do require_tool "$tool"; done
gprbuild -p -P "$ADA_TESTS" "$ADA_X" -q || { echo "gate: required tool is missing: aunit"; exit 1; }

step "Ada: build with warnings as errors (ada/)"
gprbuild -p -P ada/ricemath_linalg_small.gpr "$ADA_X" -q
gprbuild -p -P "$ADA_TESTS" "$ADA_X" -q
gprbuild -p -P ada/examples/ricemath_linalg_small_examples.gpr "$ADA_X" -q

step "Ada: gnatformat --check"
gnatformat --check -P ada/ricemath_linalg_small.gpr "$ADA_X"

step "Ada: gnatcheck"
GNATCHECK_OUT="$ADA_OBJ/lib/gnatcheck.out"
rm -f "$GNATCHECK_OUT"
if ! gnatcheck -P ada/ricemath_linalg_small.gpr "$ADA_X" -q -rules -from="$PWD/ada/gnatcheck.rules"; then
  # gnatcheck -q prints nothing on a finding; the findings are only in its output file.
  if [ -f "$GNATCHECK_OUT" ] && grep -E '^[^:[:space:]]+:[0-9]+:[0-9]+:' "$GNATCHECK_OUT"; then
    grep -E '^[^:[:space:]]+:[0-9]+:[0-9]+:' "$GNATCHECK_OUT"
  else
    echo "gate: gnatcheck found a problem; no source file, line and column in the output file"
    echo "gate: looked for: $GNATCHECK_OUT"
    [ ! -f "$GNATCHECK_OUT" ] || cat "$GNATCHECK_OUT"
  fi
  echo "gate: gnatcheck failed"
  exit 1
fi

step "Ada: gnatprove level 2 silver on the SPARK units"
gnatprove -P ada/ricemath_linalg_small.gpr "$ADA_X" --level=2 --mode=silver -j2

step "Ada: AUnit tests (Float and Long_Float)"
"$ADA_OBJ/tests/tests_main"

step "Ada: the build left no file under ada/"
test -z "$(find ada \( -name '*.ali' -o -name '*.o' -o -name '*.out' -o -name obj -o -name gnatprove \) | head -1)" || { echo "gate: the Ada build left a file under ada/"; exit 1; }

JS_TOOLS="${RICEMATH_JS_TOOLS:-$HOME/.local/share/ricemath-js-tools}"; PATH="$JS_TOOLS/node_modules/.bin:$PATH"

step "Excel: functions.json matches the JSDoc"
have node
node excel/tools/addin.mjs functions-json --check

step "Excel: tsc --strict --noEmit"
if have tsc; then
  tsc -p excel/tsconfig.json --noEmit
  if [ -d "$JS_TOOLS/node_modules/@types/node" ]; then
    tsc --noEmit --strict --erasableSyntaxOnly --rewriteRelativeImportExtensions --verbatimModuleSyntax --noUncheckedIndexedAccess --skipLibCheck --allowJs --target es2022 --module nodenext --moduleResolution nodenext --types node --typeRoots "$JS_TOOLS/node_modules/@types" excel/tests/dispatch.test.ts
  else
    echo "MISSING TOOL: @types/node (node module of the JS tools folder)"
    exit 1
  fi
fi

step "Excel: eslint (typescript-eslint strict) and prettier --check"
if have eslint && [ -d "$JS_TOOLS/node_modules/typescript-eslint" ]; then
  eslint --config excel/eslint.config.mjs --max-warnings 0 excel/src excel/tests
else
  echo "MISSING TOOL: typescript-eslint (node module of the JS tools folder)"
  exit 1
fi
if have prettier; then prettier --config excel/package.json --check excel; fi
if grep -rnE 'eslint-disable' excel --include='*.ts' --include='*.mjs' | grep -vE 'eslint-disable-next-line [@a-z/-]+ -- .+'; then
  echo "eslint-disable needs a rule and ' -- <reason>'"; exit 1
fi

step "Excel: manifest check"
have node
node excel/tools/addin.mjs check-manifest

step "Excel: custom functions under Node over the wasm module"
have node
if [ -f target/wasm32-unknown-unknown/release/ricemath_linalg_small_wasm.wasm ]; then
  RICEMATH_LINALG_SMALL_WASM="$PWD/target/wasm32-unknown-unknown/release/ricemath_linalg_small_wasm.wasm" node --experimental-strip-types --test excel/tests/*.test.ts
else
  echo "MISSING TOOL: rust target wasm32-unknown-unknown (no wasm build found)"
  exit 1
fi

step "Excel: add-in build"
have tsc
node excel/tools/addin.mjs build target/excel/dist

PATH="$PATH:$HOME/perl5/bin"; export PERL5LIB="$HOME/perl5/lib/perl5${PERL5LIB:+:$PERL5LIB}"
PERL_FILES=$(find perl -type f \( -name '*.pm' -o -name '*.t' -o -name '*.pl' -o -name Makefile.PL \) | sort)
PERL_PMS=$(find perl -type f -name '*.pm' | sort)

step "Perl: perl -c and podchecker (perl/)"
for f in $PERL_FILES; do perl -Iperl/lib -c "$f"; done
if ! have podchecker; then echo "FAILED: podchecker is required"; exit 1; fi
for f in $PERL_PMS; do
  pod_out=$(podchecker -warnings -warnings "$f" 2>&1) || { printf '%s\n' "$pod_out"; exit 1; }
  if printf '%s\n' "$pod_out" | grep -q '^\*\*\* \(ERROR\|WARNING\)'; then printf '%s\n' "$pod_out"; exit 1; fi
done

step "Perl: perlcritic severity 3 with perl/.perlcriticrc"
if have perlcritic; then
  for f in $PERL_FILES; do perlcritic --profile perl/.perlcriticrc "$f"; done
else
  echo "FAILED: perlcritic is required"; exit 1
fi
if grep -rnE '## *no critic' perl | grep -vE '## *no critic \([A-Za-z:]+\) -- .+'; then
  echo "a no critic line needs a named policy and a reason"; exit 1
fi

step "Perl: perltidy -st shows no change"
if have perltidy; then
  for f in $PERL_FILES; do perltidy --profile=perl/.perltidyrc -st "$f" | diff -u "$f" -; done
else
  echo "FAILED: perltidy is required"; exit 1
fi

step "Perl: tests under prove"
if ! perl -MFFI::Platypus=2.00 -e1 2>/dev/null; then
  echo "MISSING TOOL: perl module FFI::Platypus 2.00"
  exit 1
elif ! perl -MTest2::V0 -e1 2>/dev/null; then
  echo "MISSING TOOL: perl module Test2::V0"
  exit 1
else
  cargo build --offline --locked $J --release -p ricemath-linalg-small-capi
  mkdir -p target/perl
  if [ -f wasm/examples/fixture_results.rs ]; then
    cargo run --offline --locked $J --quiet -p ricemath-linalg-small-wasm --example fixture_results > target/perl/fixture_results.tsv
  fi
  RICEMATH_LINALG_SMALL_LIB="$PWD/target/release/libricemath_linalg_small_capi.so" RICEMATH_LINALG_SMALL_RESULTS="$PWD/target/perl/fixture_results.tsv" prove -I perl/lib -r perl/t
fi

step "MATLAB: generated files match the C header"
python3 -I tools/matlab/gen_mex.py --check

step "MATLAB: miss_hit mh_style, mh_lint, mh_metric --ci (matlab/)"
MATLAB_START=$(date +%s)
if grep -rnE 'mh:ignore_style' matlab --include='*.m' | grep -vE 'mh:ignore_style -- .+'; then
  echo "an mh:ignore_style line needs a reason after --"; exit 1
fi
if grep -rnE 'pragma Justify' matlab --include='*.m' | grep -vE 'pragma Justify\([a-z_]+, "[^"]+", "[^"]+"\)'; then
  echo "a pragma Justify line needs a metric and a reason"; exit 1
fi
for t in mh_style mh_lint; do
  if have "$t"; then "$t" matlab; fi
done
if have mh_metric; then mh_metric --ci matlab; fi

step "MATLAB: MEX gateway C lint"
have mkoctfile
if true; then
  MEX_INC="$(mkoctfile -p OCTINCLUDEDIR)"
  MEX_FLAGS="-Icapi/include -Imatlab/src -Imatlab/generated -isystem $MEX_INC -isystem $MEX_INC/octave"
  W="-Wall -Wextra -Wpedantic -Werror"
  # shellcheck disable=SC2086
  gcc -std=c99 $W -Wconversion -Wsign-conversion -Wshadow -Wstrict-prototypes -Wmissing-prototypes -Wcast-qual -Wcast-align -Wformat=2 -Wundef -Wnull-dereference -Wdouble-promotion -Wvla -fanalyzer $MEX_FLAGS -c matlab/src/mex_core.c -o /dev/null
  # shellcheck disable=SC2086
  if have clang-tidy; then clang-tidy --config-file=tools/lint/clang-tidy.yaml --quiet matlab/src/mex_core.c -- -std=c99 $MEX_FLAGS; fi
  # shellcheck disable=SC2086
  if have cppcheck; then cppcheck --enable=warning,style,performance,portability --error-exitcode=1 --inline-suppr --std=c99 --quiet -Icapi/include -Imatlab/src -Imatlab/generated matlab/src/mex_core.c; fi
fi

step "MATLAB: mkoctfile --mex build and Octave tests"
have octave
have mkoctfile
if true; then
  cargo build --offline --locked $J --release -p ricemath-linalg-small-capi
  mkdir -p target/matlab
  CFLAGS="-std=c99 -O2 -Wall -Wextra -Werror" mkoctfile --mex -Icapi/include -Imatlab/src -Imatlab/generated matlab/src/mex_core.c target/release/libricemath_linalg_small_capi.a -ldl -lpthread -lm -o target/matlab/ricemath_linalgsmall_mex.mex
  if [ -f wasm/examples/fixture_results.rs ]; then
    cargo run --offline --locked $J --quiet -p ricemath-linalg-small-wasm --example fixture_results > target/matlab/fixture_results.tsv
  else
    echo "NOTE: wasm/examples/fixture_results.rs is not present; the results file is empty"
    : > target/matlab/fixture_results.tsv
  fi
  RICEMATH_LINALG_SMALL_RESULTS="$PWD/target/matlab/fixture_results.tsv" octave --no-gui --no-window-system --norc --quiet --eval "addpath('matlab/src', 'matlab/generated', 'target/matlab', 'matlab/tests'); exit(run_tests())"
fi
echo "MATLAB steps: $(( $(date +%s) - MATLAB_START )) seconds"
# XLL (Excel C API add-in over the static library of capi/). A missing tool fails the step.
XLL_CC=x86_64-w64-mingw32-gcc
XLL_TARGET=x86_64-pc-windows-gnu
XLL_FLAGS="-std=c11 -O2 -Wall -Wextra -Wpedantic -Werror -Wconversion -Wsign-conversion -Wshadow -Wstrict-prototypes -Wmissing-prototypes -Wcast-qual -Wcast-align -Wformat=2 -Wundef -Wnull-dereference -Wdouble-promotion -Wvla -Icapi/include -Iexcel-xll/src"
XLL_LIB="target/$XLL_TARGET/release/libricemath_linalg_small_capi.a"
xll_need() { command -v "$1" >/dev/null 2>&1 || { echo "FAILED: $1 is required for the XLL steps"; exit 1; }; }
xll_target_need() { rustup target list --installed 2>/dev/null | grep -qx "$XLL_TARGET" || { echo "FAILED: the Rust target $XLL_TARGET is required for the XLL steps"; exit 1; }; }
xll_native_libs() {
  cargo rustc --offline --locked $J --release --target "$XLL_TARGET" -p ricemath-linalg-small-capi --crate-type staticlib -- --print native-static-libs 2>&1 | sed -n 's/.*native-static-libs: //p' | tail -1
}

step "XLL: capi static library (windows-gnu)"
xll_need "$XLL_CC"; xll_target_need
cargo build --offline --locked $J --release --target "$XLL_TARGET" -p ricemath-linalg-small-capi

step "XLL: cross build with -Werror"
xll_need "$XLL_CC"
mkdir -p target/xll
XLL_NATIVE=$(xll_native_libs)
[ -n "$XLL_NATIVE" ] || XLL_NATIVE="-lkernel32 -ladvapi32 -lntdll -luserenv -lws2_32 -lbcrypt -ldbghelp -lsynchronization"
# shellcheck disable=SC2086
$XLL_CC $XLL_FLAGS -shared -static-libgcc excel-xll/src/xll.c "$XLL_LIB" $XLL_NATIVE -o target/xll/ricemath_linalgsmall.xll
# shellcheck disable=SC2086
$XLL_CC $XLL_FLAGS -static-libgcc excel-xll/tests/harness.c "$XLL_LIB" $XLL_NATIVE -o target/xll/harness.exe

step "XLL: clang-tidy and cppcheck"
xll_need clang-tidy; xll_need cppcheck; xll_need "$XLL_CC"
MINGW_INC=$(echo | "$XLL_CC" -E -Wp,-v -xc - 2>&1 | sed -n 's/^ \(\/.*mingw32\/include\)$/\1/p' | head -1)
for f in excel-xll/src/xll.c excel-xll/tests/harness.c; do
  clang-tidy --config-file=excel-xll/.clang-tidy --quiet "$f" -- --target=x86_64-w64-mingw32 -isystem "$MINGW_INC" -std=c11 -Icapi/include -Iexcel-xll/src
done
cppcheck --enable=warning,style,performance,portability --error-exitcode=1 --inline-suppr --std=c11 --platform=win64 --quiet -D_WIN64 -Icapi/include -Iexcel-xll/src excel-xll/src/xll.c excel-xll/tests/harness.c

step "XLL: UDF harness under wine"
xll_need wine
mkdir -p target/xll/run target/xll/tmp
chmod 700 target/xll/run
cargo run --offline --locked $J --quiet -p ricemath-linalg-small-wasm --example fixture_results > target/xll/fixture_results.tsv
env -u WAYLAND_DISPLAY -u DISPLAY XDG_RUNTIME_DIR="$PWD/target/xll/run" TMPDIR="$PWD/target/xll/tmp" WINEPREFIX="$PWD/target/xll/wine" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml=" wine target/xll/harness.exe target/xll/ricemath_linalgsmall.xll target/xll/fixture_results.tsv tests/fixtures

step "Kotlin package tests"
if [ -f kotlin/gate.sh ]; then bash kotlin/gate.sh; else echo "Kotlin: no kotlin/gate.sh, the package is in preparation"; fi

step "PHP package tests"
if [ -f php/gate.sh ]; then bash php/gate.sh; else echo "PHP: no php/gate.sh, the package is in preparation"; fi

step "Swift package tests"
if [ -f swift/gate.sh ]; then bash swift/gate.sh; else echo "Swift: no swift/gate.sh, the package is in preparation"; fi

step "Visual Basic package tests"
if [ -f vb/gate.sh ]; then bash vb/gate.sh; else echo "Visual Basic: no vb/gate.sh, the package is in preparation"; fi

# A step of a task is a file of its own: tools/gate.d/NN-WRITER.sh, in the order of the numbers. It runs in a shell of its own.
for part in tools/gate.d/[0-9][0-9]-*.sh; do
    [ -f "$part" ] || continue
    (. "./$part")
done
printf '\nGATE GREEN\n'
