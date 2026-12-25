Plan: add src/inverse.rs, src/spaces.rs on top of rref (Ratio, i128, caller buffers); new Error::RankDeficient.
Tests in tests/spaces.rs from hand values + generated fixture tests/fixtures/spaces.tsv (tools/oracle/gen_spaces.py).
Spec yaml per function, docs, CHANGELOG, PLAN. Gate last.
src done, next tests+generator
tests pass; next spec yaml, docs, gate
done; gate red only at wasm package.mjs (needs bindings, out of scope); NEEDS_OWNER.json written
