set -euo pipefail

BIN="$PWD/target/language-gate-tools/bin"
mkdir -p "$BIN"
for name in bash dirname readlink; do
  ln -sf "$(command -v "$name")" "$BIN/$name"
done

scripts=(kotlin/gate.sh php/gate.sh swift/gate.sh vb/gate.sh)
tools=(kotlinc php swift dotnet)
for index in "${!scripts[@]}"; do
  script="${scripts[$index]}"
  tool="${tools[$index]}"
  if grep -n 'S[K]IPPED' "$script"; then
    echo "ERROR: $script contains a skipped-tool check" >&2
    exit 1
  fi
  if output=$(PATH="$BIN" /bin/bash "$PWD/$script" 2>&1); then
    status=0
  else
    status=$?
  fi
  if [ "$status" -ne 1 ] || ! printf '%s\n' "$output" | grep -Fxq "MISSING TOOL: $tool"; then
    printf 'ERROR: %s returned %s or missed its tool message\n%s\n' "$script" "$status" "$output" >&2
    exit 1
  fi
done

echo "Language gate missing-tool checks passed"
