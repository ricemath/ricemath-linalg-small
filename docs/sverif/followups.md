KEY_TAIL: SVERIF-FIX-R3-1-REMAINING-PROPERTIES
TITLE: Linalgsmall SVERIF recheck 3 fix: add the missing spaces properties and size-7 checks
SIZE: m
DEPENDS_ON: none
TEXT: Finding F7 stays open for D2.11, D3.2, D3.7, D4.3, D4.8, D4.9 and D4.11 to D4.16. No ignored test belongs to this row. Add the missing checks with generated reference values. Files it may change: tests/sverif.rs, tools/sverif/fresh_points.py, tests/sverif/generated/fresh_points.tsv. Limits: tests only. Pass when: `tools/gate.sh` exits 0 and its last line is `GATE GREEN`.
CRITERIA:
1. Given fresh multiply and identity inputs, when tests/sverif.rs runs, then the outputs equal generated oracle values.
2. Given fresh least-squares and projection cases, when tests/sverif.rs runs, then squared-norm minimality, symmetry and P A = A hold.
3. Given inverse, matrix_power and solve_general with short buffers, when tests/sverif.rs runs, then the named Length error is returned and exact lengths pass.
4. Given sizes up to 7, when tests/sverif.rs runs, then inverse of inverse and the determinant properties hold.

KEY_TAIL: SVERIF-FIX-R3-2-ERROR-MAPPING-AUDIT
TITLE: Linalgsmall SVERIF recheck 3 fix: audit all error variant mappings in the bindings
SIZE: m
DEPENDS_ON: none
TEXT: Finding F7 stays open for D5.3, D5.6 and D5.17. Write is reserved and unreachable in 0.1, so prove the five reachable variants and the name mapping in each binding. Files it may change: tests/sverif.rs, tools/sverif/fresh_points.py, tests/sverif/generated/fresh_points.tsv. Limits: tests only. Pass when: `tools/gate.sh` exits 0 and its last line is `GATE GREEN`.
CRITERIA:
1. Given each reachable error variant, when tests/sverif.rs runs, then the C code, name and fields match the documented mapping.
2. Given the Write variant, when tests/sverif.rs runs, then no public function returns it.
