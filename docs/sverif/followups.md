KEY_TAIL: SVERIF-FIX-R2-1-RREF-RANGE
TITLE: Linalgsmall SVERIF recheck fix: extend the RREF intermediate range
SIZE: m
DEPENDS_ON: none
TEXT: Finding F3 remains open for RREF. The original rank regression now passes. Turn on rref_of_the_full_rank_5_by_5_has_no_early_overflow in tests/sverif.rs. Keep its strict rank and identity assertions. Retain shape, length and genuine overflow errors.
Files it may change: src/echelon.rs, src/wide.rs, tests/echelon.rs, tests/sverif.rs, docs/methods/echelon.md.
Pass when: `tools/gate.sh` exits 0 and its last line is `GATE GREEN`.
CRITERIA:
1. Given the full-rank matrix in tests/sverif.rs, when rref_of_the_full_rank_5_by_5_has_no_early_overflow runs without ignore, then it returns rank 5 and the identity matrix.
2. Given singular and rectangular matrices, when tests/echelon.rs runs, then existing rank and RREF values remain exact.
3. Given an unrepresentable rational result or shape, when tests/echelon.rs runs its overflow cases, then Overflow is returned without a panic.

KEY_TAIL: SVERIF-FIX-R2-2-ORACLE-AND-PROPERTIES
TITLE: Linalgsmall SVERIF recheck fix: complete fresh spaces points and properties
SIZE: m
DEPENDS_ON: none
TEXT: Finding F7: D2.10-D2.19, D3.2, D3.7, D3.15, D4.3-D4.16 remain incomplete where the report says SKIPPED. No ignored test belongs to this row; add the missing checks. Use the existing oracle modules without editing them. Generate every reference value. Prove the exact i128 maximum separately from 2^126. Stop at a useful boundary if writing exceeds 40 minutes.
Files it may change: tests/sverif.rs, tools/sverif/fresh_points.py, tests/sverif/generated/fresh_points.tsv.
Limits: tests only.
Pass when: `tools/gate.sh` exits 0 and its last line is `GATE GREEN`.
CRITERIA:
1. Given fresh spaces matrices absent from fixtures, when tests/sverif.rs runs, then column/row spaces, general solutions, least squares, residuals and projections agree with generated exact reference values.
2. Given fresh small matrices, when tests/sverif.rs runs, then powers 0 through 12, power addition, RREF idempotence, inverse round trips, primitive null vectors and Cayley-Hamilton through size 7 pass, including singular and rectangular edge cases where defined.
3. Given all workspace and empty-shape boundaries named in the report, when tests/sverif.rs runs, then exact lengths pass and short buffers fail with the named error.
4. Given a generated determinant equal to i128::MAX and an out-of-range determinant, when tests/sverif.rs runs, then the first is exact and the second returns Overflow.

KEY_TAIL: SVERIF-FIX-R2-3-BINDING-AGREEMENT
TITLE: Linalgsmall SVERIF recheck fix: verify fresh binding agreement and error mappings
SIZE: m
DEPENDS_ON: none
TEXT: Finding F7: D5.3, D5.6, D5.14, D5.17 and D5.20 lack complete evidence. No ignored test belongs to this row. Existing fixture replay passes. Add shared fresh-point comparisons, and audit reachable errors and their public fields. Record reserved Write as unreachable instead of inventing a public producer.
Files it may change: capi/tests/boundary.rs, capi/tests/spaces.rs, wasm/tests/package.mjs, wasm/tests/spaces_replay.mjs, go/cgo/linalgsmallcgo_test.go, python/tests/test_package.py, tests/sverif.rs, tools/sverif/fresh_points.py, tests/sverif/generated/fresh_points.tsv.
Limits: tests only.
Pass when: `tools/gate.sh` exits 0 and its last line is `GATE GREEN`.
CRITERIA:
1. Given one generated fresh point per exposed function, when the C, Node, Go, Python and Rust tests in the named files run, then each agrees with the exact oracle and preserves full-width integers and fractions.
2. Given fresh inputs for all six cgo functions, when TestAgreementOnFixtureRows or a new fresh-agreement test runs in go/cgo/linalgsmallcgo_test.go, then pure Go and cgo agree on results and errors.
3. Given each reachable native error, when the named boundary and binding error tests run, then status, variant and argument fields match the documented mapping; reserved Write is explicitly excluded.

KEY_TAIL: SVERIF-FIX-R2-4-DOC-AND-ERROR-AUDIT
TITLE: Linalgsmall SVERIF recheck fix: complete range and error documentation audit
SIZE: m
DEPENDS_ON: none
TEXT: Findings F8 and F7: D6.2, D6.6, D7.3 and D7.8 need a full per-function audit. trace, transpose, identity and is_symmetric can return shape Overflow but their error docs name only Length. No ignored test belongs to this row. Keep signatures and arithmetic unchanged.
Files it may change: src/inverse.rs, tests/sverif.rs, docs/sverif/report.md, docs/methods/inverse.md.
Pass when: `tools/gate.sh` exits 0 and its last line is `GATE GREEN`.
CRITERIA:
1. Given usize::MAX dimensions, when tests/sverif.rs calls the four helpers named in F8, then each returns Overflow without a panic and its doc lists that error.
2. Given all 24 public functions, when the documentation audit and cargo doc tests run, then each has explicit integer units, valid range, source reference and all reachable errors or a precise inherited error link.
3. Given each error listed by a function range_note, when the test audit runs in tests/sverif.rs, then an identified test proves it with an independent expectation or the report records the exact unresolved gap.

KEY_TAIL: SVERIF-FIX-R2-5-LOCAL-TEMP-GATE
TITLE: Linalgsmall SVERIF recheck fix: isolate unpacked package from the workspace
SIZE: m
DEPENDS_ON: none
TEXT: Finding F9. The prescribed run-local TMPDIR puts the unpacked crate inside the enclosing Cargo workspace, and the gate exits 1. No ignored test belongs to this row. Preserve the standalone package test and offline dependency patch.
Files it may change: tools/gate.sh, tests/package_workflow.rs.
Pass when: `tools/gate.sh` exits 0 and its last line is `GATE GREEN`.
CRITERIA:
1. Given TMPDIR under target/sverif-tmp and a local cache, when tools/gate.sh runs, then the unpacked crate tests run and the last line is GATE GREEN.
2. Given a standalone unpacked crate, when tests/package_workflow.rs checks the gate, then the test isolation still rejects python3, node and git and uses the checked number crate offline.
