# Assistant data: an entry for each function, true examples, a word search that finds them.
step "assistant: functions.json, questions and the copy in the Python package"
cargo build --offline --locked $J --release -p ricemath-linalg-small-capi
ASSISTANT_PKG="target/assistant-pkg"
mkdir -p "$ASSISTANT_PKG/pyrmathlinalgsmall"
cp python/pyrmathlinalgsmall/*.py "$ASSISTANT_PKG/pyrmathlinalgsmall/"
for lib in libricemath_linalg_small_capi.so libricemath_linalg_small_capi.dylib ricemath_linalg_small_capi.dll; do
  if [ -f "target/release/$lib" ]; then cp "target/release/$lib" "$ASSISTANT_PKG/pyrmathlinalgsmall/"; fi
done
PYTHONPATH="$ASSISTANT_PKG" python3 tools/check_assistant.py pyrmathlinalgsmall --self-test
PYTHONPATH="$ASSISTANT_PKG" python3 tools/check_assistant.py pyrmathlinalgsmall
