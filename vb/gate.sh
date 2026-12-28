#!/usr/bin/env bash
# Visual Basic package gate: builds the C# assembly and the VB projects, runs the tests and the example of the page.
set -euo pipefail
cd "${BASH_SOURCE[0]%/*}/.."
command -v dotnet >/dev/null 2>&1 || { echo "SKIPPED: Visual Basic: dotnet is not installed, nothing was tested"; exit 0; }
cargo build --release --offline --locked -p ricemath-linalg-small-capi
NATIVE="$PWD/target/release/libricemath_linalg_small_capi.so"
[ -f "$NATIVE" ] || { echo "ERROR: $NATIVE was not built"; exit 1; }
# The replay data is the committed files tests/fixtures/values.tsv and spaces.tsv, as in the C# step.
# No command of the C# step writes data, so there is nothing to generate here.
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1 DOTNET_SKIP_FIRST_TIME_EXPERIENCE=1
OUT=target/vb
rm -rf "$OUT/nosrc" "$OUT/page"
mkdir -p "$OUT/nosrc" "$OUT/page"
SRC="-p:RestoreSources=$PWD/$OUT/nosrc"
dotnet build vb/tests/RiceMath.LinalgSmall.Vb.Tests.vbproj -c Release -warnaserror "$SRC" -nologo -v quiet
dotnet build vb/example/Example.vbproj -c Release -warnaserror "$SRC" -nologo -v quiet
RICEMATH_LINALG_SMALL_LIB="$NATIVE" dotnet "$OUT/bin/RiceMath.LinalgSmall.Vb.Tests/Release/net10.0/RiceMath.LinalgSmall.Vb.Tests.dll"
# The example and its output come from the page.
python3 -I - vb/README.md "$OUT/page" <<'PY'
import re, sys
from pathlib import Path
text = Path(sys.argv[1]).read_text(encoding="utf-8")
code = re.search(r"Save this complete example as `Program.vb`:\n\n```vb\n(.*?)```", text, re.S)
out = re.search(r"\nOutput:\n\n```text\n(.*?)```", text, re.S)
if not code or not out:
    sys.exit("ERROR: the page has no example or no output")
Path(sys.argv[2], "Program.vb").write_text(code.group(1), encoding="utf-8")
Path(sys.argv[2], "expected.txt").write_text(out.group(1), encoding="utf-8")
PY
diff -u "$OUT/page/Program.vb" vb/example/Program.vb || { echo "ERROR: vb/example/Program.vb differs from the page"; exit 1; }
RICEMATH_LINALG_SMALL_LIB="$NATIVE" dotnet "$OUT/bin/Example/Release/net10.0/Example.dll" > "$OUT/page/actual.txt"
diff -u "$OUT/page/expected.txt" "$OUT/page/actual.txt" || { echo "ERROR: the output of the page example differs"; exit 1; }
echo "Visual Basic: tests and page example passed"
