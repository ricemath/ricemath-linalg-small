#!/usr/bin/env bash
# Builds wasm/js/linalg_small.wasm from the Rust crate, for the npm package.
# Run from anywhere: bash wasm/build-npm.sh
set -euo pipefail
cd "$(dirname "$0")/.."
cargo build --locked --release -p ricemath-linalg-small-wasm --target wasm32-unknown-unknown
cp target/wasm32-unknown-unknown/release/ricemath_linalg_small_wasm.wasm wasm/js/linalg_small.wasm
cp LICENSE-MIT LICENSE-APACHE NOTICE wasm/js/
