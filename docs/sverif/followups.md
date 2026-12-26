KEY_TAIL: SVERIF-FIX-1-WIDE-INTERMEDIATES
TITLE: Linalgsmall SVERIF fix 1: determinant, solve and rank give Overflow only when the result does not fit in i128
SIZE: m
DEPENDS_ON: none
TEXT: Findings F1, F2 and F3 of docs/sverif/report.md. The ignored tests f1_determinant_of_a_diagonal_of_2_pow_40, f1_determinant_of_a_diagonal_at_the_range_end, f1_determinant_overflows_before_the_result_does, f2_solve_overflows_before_the_result_does and f3_rank_overflows_for_a_full_rank_5_by_5 in tests/sverif.rs must pass and lose their ignore marks. Widen the intermediate arithmetic (for example a 256-bit product with exact division) or change the order of the operations, so that Overflow means that the exact result does not fit; if that is not possible, state the real size limit in spec/*.yaml and in the docs and keep the tests as proofs of that limit. Check adjugate, characteristic_polynomial and rref for the same early Overflow and add a test for each. Files it may change: src/determinant.rs, src/solve.rs, src/echelon.rs, src/polynomial.rs, spec/determinant.yaml, spec/solve.yaml, spec/rank.yaml, tests/sverif.rs. Pass when: `tools/gate.sh` exits 0 and its last line is `GATE GREEN`.
CRITERIA:
1. Given diag(2^40, 2^40, 2^40), when determinant runs, then it returns Ok(2^120); proved by f1_determinant_of_a_diagonal_of_2_pow_40 in tests/sverif.rs.
2. Given diag(2^62, 2^62, 4), when determinant runs, then it returns Ok(2^126); proved by f1_determinant_of_a_diagonal_at_the_range_end in tests/sverif.rs.
3. Given the 5 by 5 matrix of f1_determinant_overflows_before_the_result_does, when determinant runs, then it returns the oracle value 96118825170317280057137916821.
4. Given the 2 by 2 system of f2_solve_overflows_before_the_result_does, when solve runs, then it returns the oracle denominator and numerators.
5. Given the 5 by 5 matrix of f3_rank_overflows_for_a_full_rank_5_by_5, when rank runs, then it returns Ok(5).
6. Given a determinant that does not fit in i128, when determinant runs, then it still returns Error::Overflow without a panic (tests/sverif.rs determinant_at_the_i128_boundary).

KEY_TAIL: SVERIF-FIX-2-BINDING-REPLAYS
TITLE: Linalgsmall SVERIF fix 2: replay the inverse and spaces fixtures in the C and Python bindings
SIZE: m
DEPENDS_ON: none
TEXT: Finding F5 of docs/sverif/report.md. Add replays of tests/fixtures/spaces.tsv for the 18 inverse and spaces functions in capi/tests/spaces.rs (16 are not tested) and in python/tests/test_package.py (spaces.tsv is not read). Files it may change: capi/tests/spaces.rs, python/tests/test_package.py. Limits: tests only.
Pass when: `tools/gate.sh` exits 0 and its last line is `GATE GREEN`.
CRITERIA:
1. Given tests/fixtures/spaces.tsv, when capi/tests/spaces.rs runs, then each of the 18 rm_python_* functions is called on its fixture rows and gives the fixture value.
2. Given tests/fixtures/spaces.tsv, when python/tests/test_package.py runs, then each of the 18 functions gives the fixture value as int or fractions.Fraction.
3. Given a fixture row with an error kind, when the C and Python tests run, then the error status and the LinalgError kind match the kind.

KEY_TAIL: SVERIF-FIX-3-DOCS-AND-WRITE
TITLE: Linalgsmall SVERIF fix 3: CHANGELOG, spec type name and the Write variant
SIZE: m
DEPENDS_ON: none
TEXT: Findings F4 and F6 of docs/sverif/report.md. List the 16 inverse and spaces functions in CHANGELOG.md; write `Fraction` for `Ratio` in spec/inverse.yaml and spec/spaces.yaml; add "exact integer; no float" to the doc of each function of src/inverse.rs and src/spaces.rs; and either document in src/error.rs that Error::Write is not returned by any function of 0.1 or remove its use from the docs. Files it may change: CHANGELOG.md, spec/inverse.yaml, spec/spaces.yaml, src/inverse.rs, src/spaces.rs, src/error.rs (doc comments only), tests/sverif.rs. Pass when: `tools/gate.sh` exits 0 and its last line is `GATE GREEN`.
CRITERIA:
1. Given CHANGELOG.md, when `grep -c` runs for each of the 24 function names, then each name is found at least once; proved by a Rust test in tests/sverif.rs that reads the file.
2. Given spec/inverse.yaml and spec/spaces.yaml, when they are read, then they contain no word `Ratio` in a signature.
3. Given src/error.rs, when the doc of Error::Write is read, then it says if any function returns it.
