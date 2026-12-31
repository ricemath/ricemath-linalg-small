# Language parity: the names of the C library, and the programs of docs/c-api.md.
step "C library exports equal the C header"
cargo build --offline --locked --release --manifest-path capi/Cargo.toml
python3 -I tools/check_language_functions.py --exports target/release/libricemath_linalg_small_capi.so

step "complete C programs of docs/c-api.md"
python3 -I tools/check_c_page.py docs/c-api.md target/c-page capi/include target/release
