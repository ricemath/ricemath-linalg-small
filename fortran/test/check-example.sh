#!/usr/bin/env bash
# Given the guide example, when it runs, then its output is exactly 2.
set -euo pipefail
output=$("$@")
test "$output" = "2"
printf '%s\n' "$output"
