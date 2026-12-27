# SVERIF recheck 1: ricemath-linalg-small 0.1

Base: 78f8d05a4d8969fe9dfff3866abca2f1d58a3ed2. Date: 2026-12-26.
The launcher also supplied the documentation fix in merge d3de992 before this recheck.
Oracle route O: Python Fraction elimination and Leibniz sums from tools/oracle/.
`python3 -I tools/sverif/fresh_points.py` writes 617 exact rows; mpmath 1.3.0 imports.
The extra 130 rows check inverse, trace, transpose, symmetry and Sylvester minors.
No float tolerance or external upstream source applies.

## Grade: C

The lowest open grade is C (F3). Missing verification remains B (F7).

## Findings

| id | grade | status | proof |
|---|---|---|---|
| F1 | C | closed | All three determinant regressions pass: f1_determinant_of_a_diagonal_of_2_pow_40, f1_determinant_of_a_diagonal_at_the_range_end, f1_determinant_overflows_before_the_result_does. |
| F2 | C | closed | f2_solve_overflows_before_the_result_does passes with the original oracle denominator and numerators. |
| F3 | C | open in part | Rank regression passes. Adjugate and polynomial diagonal regressions pass. Strict rref_of_the_full_rank_5_by_5_has_no_early_overflow fails: Err(Overflow { function: "rref" }) versus Ok(5), before checking the identity output. Its oracle determinant is nonzero; the RREF is identity. This is a documented intermediate-range limit, retained below A under the original verification goal. |
| F4 | B | closed | specs_have_no_ratio_and_error_write_doc_says_unreturned passes. src/error.rs states that no function of release 0.1 returns Write. D3.10 remains literally false, with this explicit exception. |
| F5 | B | closed | C spaces replay: 5 passed, covers all 18 exports. Python wheel: 16 passed, includes all five spaces replay groups. Go pure/cgo and Node replays pass. rm_python_* remains the existing C prefix; no rename is required. |
| F6 | B | closed | changelog_names_all_24_functions and specs_have_no_ratio_and_error_write_doc_says_unreturned pass. All 18 inverse/spaces functions now have exact-integer/no-float docs. |
| F7 | B | open | Remaining SKIPPED cells include missing fresh spaces points, full property coverage, binding fresh agreement and complete doc/error audits. Tools are now available; absence of a test is no longer blamed on missing mpmath or an unbuilt wheel. |
| F8 | B | open | D6.6: trace, transpose, identity and is_symmetric docs omit shape Overflow. helper_dimension_overflows_are_errors passes for all four. No implementation changed here. |
| F9 | B | open | Local-TMPDIR gate exits 1: current package believes it is in a workspace when it is not; final line FAILED: tests of the unpacked package. The same limitation was recorded before this recheck. |

`cargo test --offline --test sverif`: 29 passed, 0 failed, 1 ignored.
The one ignored test names F3 and asserts both rank and identity; it no longer accepts Overflow.
`cargo test --offline --test sverif -- --ignored` reproduces the F3 failure.
`cargo public-api --version` still fails: no such command. Source declarations serve as the inventory.
`cargo test --offline --test spaces`: 14 passed. C spaces tests: 5 passed.
`cargo test --offline --doc`: 25 passed. Wheel tests: 16 passed. Node gate tests: 14 passed.
Remaining SKIPPED reasons below distinguish untested coverage from unavailable tools.

## Historical baseline output

The following output is from the first check, before the fix rows. Current results are above.

Output of `cargo test --offline --test sverif -- --ignored` (5 tests fail, as the findings say):

```
test f1_determinant_of_a_diagonal_of_2_pow_40 ... FAILED
  left: Err(Overflow { function: "determinant" })  right: Ok(1329227995784915872903807060280344576)
test f1_determinant_of_a_diagonal_at_the_range_end ... FAILED
  left: Err(Overflow { function: "determinant" })  right: Ok(85070591730234615865843651857942052864)
test f1_determinant_overflows_before_the_result_does ... FAILED
  left: Err(Overflow { function: "determinant" })  right: Ok(96118825170317280057137916821)
test f2_solve_overflows_before_the_result_does ... FAILED
  left: Err(Overflow { function: "solve" })  right: Ok(1775680613679157504918945417408375243)
test f3_rank_overflows_for_a_full_rank_5_by_5 ... FAILED
  left: Err(Overflow { function: "rank" })  right: Ok(5)
test result: FAILED. 0 passed; 5 failed; 0 ignored; 0 measured; 16 filtered out
```

Without `--ignored`: 16 passed, 0 failed, 5 ignored.

## Statements

| id | result | evidence |
|---|---|---|
| D1.1 | yes | `grep -n 'pub fn' src/*.rs`: determinant, solve, adjugate, rank, rref, characteristic_polynomial with the PLAN.md signatures |
| D1.2 | yes | src/inverse.rs: 9 `pub fn` as in spec/inverse.yaml |
| D1.3 | yes | src/spaces.rs: 9 `pub fn` as in spec/spaces.yaml |
| D1.4 | yes | src/lib.rs `pub use echelon::{Fraction, ..}`, `pub type Ratio`; `GeneralSolution` in src/spaces.rs:322 |
| D1.5 | yes | 6 + 9 + 9 = 24 functions in PLAN.md and spec/*.yaml, same names |
| D1.6 | yes | `grep -n 'Float\|f32\|f64' src/*.rs` has no hit |
| D1.7 | yes | PROVENANCE.md: no upstream code |
| D1.8 | yes | `grep -rniE 'hermite\|smith\|bigint' src/` has no hit |
| D1.9 | yes | `specs_have_no_ratio_and_error_write_doc_says_unreturned`: both specs use Fraction. |
| D1.10 | yes | `grep -rnE 'todo!\|unimplemented!\|panic!' src/` has no hit; no `status: planned` |
| D1.11 | yes | src/error.rs:5-36: six variants, `non_exhaustive`, Copy, Eq, Display |
| D1.12 | yes | `cargo tree -e normal --offline`: only ricemath-core (num_core) and its libm; `#![no_std]` src/lib.rs:18 |
| D2.1 | yes | `determinant_fresh_points` and all three F1 regressions pass; F1 closed. |
| D2.2 | yes | `empty_matrix_cases` |
| D2.3 | yes | `solve_fresh_points` and `f2_solve_overflows_before_the_result_does` pass; F2 closed. |
| D2.4 | yes | `solve_fresh_points` compares the reduced denominator with the oracle; `properties_det_adjugate_charpoly_inverse` |
| D2.5 | yes | `adjugate_and_characteristic_polynomial_fresh_points` (51 rows) |
| D2.6 | yes | same test (49 rows); `properties_det_adjugate_charpoly_inverse` checks Cayley-Hamilton and the last coefficient |
| D2.7 | yes | `rank_rref_fresh_points` and `f3_rank_overflows_for_a_full_rank_5_by_5` pass. RREF residual: F3. |
| D2.8 | yes | same test (113 rows): value, rank as return value |
| D2.9 | yes | `inverse_and_matrix_helpers_fresh_points`: fresh inverse values from tools/oracle/gen_spaces.py. |
| D2.10 | yes | `matrix_power_edges` (powers 0, 1, -1 singular, i64::MIN); powers 0 to 12 not run: SKIPPED part |
| D2.11 | SKIPPED | Rechecked: fresh trace, transpose and symmetry pass in `inverse_and_matrix_helpers_fresh_points`; multiply and identity still have examples only, no fresh oracle rows (F7). |
| D2.12 | yes | `inverse_and_matrix_helpers_fresh_points`: fresh symmetry and leading Leibniz minors check Sylvester. |
| D2.13 | yes | `properties_spaces`: A times each null vector is 0 and rank + nullity = columns |
| D2.14 | SKIPPED | Rechecked generator coverage: no fresh points for column and row space |
| D2.15 | yes | `properties_spaces` (nullity = columns - rank) |
| D2.16 | SKIPPED | Rechecked generator coverage: no fresh least-squares points |
| D2.17 | SKIPPED | `GeneralSolution` has `Inconsistent` and `Solution {nullity}` (src/spaces.rs:322-330, read); no fresh points |
| D2.18 | SKIPPED | Rechecked generator coverage: no fresh points |
| D2.19 | SKIPPED | Rechecked generator coverage: no fresh points |
| D2.20 | yes | `rank_rref_fresh_points` compares `Fraction` values, which `Fraction::new` reduces |
| D3.1 | yes | `length_errors_name_argument_and_counts` (0, one too few, one too many; 6 functions) |
| D3.2 | yes | `length_errors_for_work_and_out_slices` and `_2`: one short fails, exact works (determinant, adjugate, solve, characteristic_polynomial, rank, rref); inverse, matrix_power, solve_general sizes SKIPPED |
| D3.3 | yes | `length_errors_name_argument_and_counts` matches name "a", expected 4 and found |
| D3.4 | yes | Extreme-entry tests and original F1/F2/F3 regressions pass. RREF still overflows early: F3. |
| D3.5 | yes | `dimension_product_overflow` |
| D3.6 | yes | `singular_and_rank_deficient_errors`: zero matrix and equal rows for solve and inverse |
| D3.7 | yes | `empty_matrix_cases`: n = 0 gives `InvalidInput` in inverse and matrix_power; determinant 1 and polynomial [1] for n = 0; spaces functions SKIPPED |
| D3.8 | yes | `singular_and_rank_deficient_errors`: least_squares_exact and projection_matrix give `RankDeficient` |
| D3.9 | yes | `specs_have_no_ratio_and_error_write_doc_says_unreturned`: Write is explicitly documented as unreturned in release 0.1. |
| D3.10 | no | Write remains reserved and unreachable; this is now explicit in src/error.rs. F4 documentation defect closed; no claim that all six variants are reachable. |
| D3.11 | yes | `solve_fresh_points` keeps a sentinel in `out` on `Singular`; the doc of solve says "out is unchanged" (src/solve.rs:19); other functions not checked |
| D3.12 | yes | `extreme_entries_never_panic_and_never_lie`, `dimension_product_overflow`, `empty_matrix_cases` (dimensions 0 and usize::MAX) |
| D3.13 | yes | `empty_matrix_cases`: rank 0 and rref 0 |
| D3.14 | yes | Fresh rows give exact values or Overflow; original determinant/solve/rank regressions now pass. RREF remains F3. |
| D3.15 | SKIPPED | F1 range-end regression now returns 2^126. `determinant_at_the_i128_boundary` rejects 2^127. Exact i128::MAX is still absent from generated cases (F7); 2^126 is not that boundary. |
| D3.16 | yes | `matrix_power_edges` |
| D3.17 | yes | `multiply_zero_dimensions_and_length_errors`: zero inner size fills six zeros; empty result and mismatched a/b lengths checked. |
| D3.18 | yes | 1 by 1 rows in `fresh_points.tsv` for determinant, adjugate, polynomial, rank, rref, solve |
| D4.1 | yes | tests/solve.rs `properties_for_sizes_up_to_seven` (existing) and the adjugate check of `properties_det_adjugate_charpoly_inverse` |
| D4.2 | yes | `determinant_transpose_scale_swap_and_rank_properties` checks transpose, scaling and row swap for n=1..4; existing product property also passes. |
| D4.3 | yes | same test, n 1 to 4 (n up to 7 SKIPPED) |
| D4.4 | yes | same test: last coefficient is (-1)^n det |
| D4.5 | SKIPPED | `properties_spaces` and `nullspace_fixtures_rank_and_orthogonality` pass; re-read tests/spaces.rs: no gcd assertion on every returned basis vector (F7). |
| D4.6 | yes | `determinant_transpose_scale_swap_and_rank_properties` checks transposed rank and bound; `properties_spaces` checks rank-nullity. |
| D4.7 | yes | `solve_fresh_points` against the oracle |
| D4.8 | yes | inverse times det = adjugate; inverse of inverse SKIPPED |
| D4.9 | SKIPPED | Rechecked existing tests/spaces.rs and tests/sverif.rs: this full property still lacks a test (F7). |
| D4.10 | yes | Workspace gate ran tests/echelon.rs::rectangular_properties_and_idempotence: passed, including rank equality and rational-row scaling before a second RREF. |
| D4.11 | SKIPPED | Recheck: least_squares_fixtures proves A transpose times residual is zero; comparison of squared norms with alternative solutions is still missing (F7). |
| D4.12 | SKIPPED | Recheck: projection_matrix_is_idempotent passes; symmetry and P A = A are still not asserted together on fresh cases (F7). |
| D4.13 | SKIPPED | Rechecked existing tests/spaces.rs and tests/sverif.rs: this full property still lacks a test (F7). |
| D4.14 | SKIPPED | Rechecked existing tests/spaces.rs and tests/sverif.rs: this full property still lacks a test (F7). |
| D4.15 | SKIPPED | Rechecked existing tests/spaces.rs and tests/sverif.rs: this full property still lacks a test (F7). |
| D4.16 | SKIPPED | Rechecked existing tests/spaces.rs and tests/sverif.rs: this full property still lacks a test (F7). |
| D5.1 | yes | header: rm_linalgsmall_ determinant, solve, adjugate, rank, rref, characteristic_polynomial |
| D5.2 | yes | header has the 18 `rm_python_*` names; the prefix is an API doc finding (F5) |
| D5.3 | SKIPPED | C spaces replay and boundary tests exercise native errors. Write has no public producer; forcing all six through public calls is impossible in 0.1 (documented F4 exception). |
| D5.4 | yes | `capi/tests/boundary.rs` and the gate C replay; see F5 for the gaps of the 18 others |
| D5.5 | yes | `grep -c '^export function' wasm/js/index.d.ts` gives 25 (24 + init) |
| D5.6 | SKIPPED | Gate Node error tests pass for Length, Overflow, InvalidInput and Singular; all-variant mapping is not proved. Write is reserved (F7). |
| D5.7 | yes | Gate Node test `full width integers, overflow and rejected arguments release memory` checks determinants above 2^53 exactly. |
| D5.8 | yes | Gate Node tests: 14 passed; values.tsv and inverse/nullspace/least-squares/definiteness spaces replays run. |
| D5.9 | yes | `grep -hn '^func [A-Z]' go/*.go`: 70 exported funcs (24 functions, types and helpers) |
| D5.10 | yes | go/go.mod has no `require`; `ls go/go.sum` fails |
| D5.11 | yes | go/errors.go: `Err*` values and error types for the six variants (24 hits) |
| D5.12 | yes | `CGO_ENABLED=1 GOPROXY=off GOTOOLCHAIN=local go -C go test -count=1 ./...`: pure and cgo packages pass. |
| D5.13 | yes | `grep -hn '^func [A-Z]' go/cgo/*.go` gives 13 (6 functions plus helpers); no finding |
| D5.14 | SKIPPED | Go cgo `TestAgreementOnFixtureRows` and `TestInvalidInputsHaveTheSameErrorAsPureGo` pass. Re-read: fixture inputs only, no fresh-point comparison (F7). |
| D5.15 | yes | `__all__` has 26 names (read) |
| D5.16 | yes | `python3 -I python/tests/check_wheel.py`: 16 tests pass; space replay uses recursive `exact` checks of int/Fraction types. |
| D5.17 | SKIPPED | Wheel `test_errors` and space fixture error checks pass. Singular and RankDeficient map to input errors; Write is unreachable. Full variant/name audit still missing (F7). |
| D5.18 | yes | python/pyrmathlinalgsmall/__init__.py `multiply` doc says two matrices given as lists of rows; wheel doctest passes. |
| D5.19 | yes | Wheel replay: test_spaces_inverse_fixtures, test_spaces_matrix_fixtures, test_spaces_basis_fixtures, test_spaces_fitting_fixtures and test_spaces_definiteness_fixtures pass. |
| D5.20 | SKIPPED | Rechecked binding suites: all available replays pass, but they use fixtures. No shared fresh point per exposed function across the five bindings (F7). |
| D5.21 | yes | Gate coverage check reports 24 of 24 for all 13 named binding folders, including Ada, COBOL, C#, Excel/XLL, Fortran, Java, MATLAB, Perl and R. |
| D6.1 | yes | Doc inventory: all 24 pub fn comments have Examples, Errors and References. `cargo test --offline --doc`: 25 passed (24 functions plus Ratio alias). |
| D6.2 | SKIPPED | All 24 docs have References; re-read spec range_note and doc comments. No complete per-function units/range audit yet (F7). |
| D6.3 | yes | the gate step `tools/bibliography.py --check` (see the gate result) |
| D6.4 | yes | docs/missing-citations.txt lists determinant, rank, solve, characteristic_polynomial, is_positive_definite_exact |
| D6.5 | yes | All 18 inverse/spaces function docs now state exact integer; no float. Other six functions describe integer or rational results. |
| D6.6 | no | Recheck found trace, transpose, identity and is_symmetric docs name Length only, but helper_dimension_overflows_are_errors proves shape Overflow. F8: incomplete error docs. |
| D6.7 | yes | `grep -rn 'unsafe' src` only `forbid(unsafe_code)`; capi/src: 53 `unsafe {` blocks, 53 SAFETY comments |
| D6.8 | yes | Read all eight range_note entries against src checks: inverse 2*n*n, power 5*n*n, solve_general rows*(columns+1); six core sizes match focused length tests. |
| D6.9 | yes | Name inventory command: README and CHANGELOG: all 24 functions named; `changelog_names_all_24_functions` passes. |
| D7.1 | yes | tests/fixtures/MANIFEST names both generators; `grep -rn 'ricemath' tools/oracle/*.py` has no hit |
| D7.2 | yes | gen_fixtures.py: Leibniz and `Fraction`; the crate: Bareiss and Faddeev-LeVerrier |
| D7.3 | SKIPPED | Re-read test names and comparison bodies in spaces and SVERIF: independent oracle assertions exist; full per-function audit not complete (F7). |
| D7.4 | yes | `grep -rn 'abs_diff\|epsilon\|tol' tests/*.rs` has no hit outside this file |
| D7.5 | yes | One ignored SVERIF regression names open F3; original five finding regressions are active and pass. |
| D7.6 | yes | values.tsv rows: determinant 82, solve 81, rank 101, rref 101, adjugate 68, characteristic_polynomial 68 |
| D7.7 | yes | the five test files exist |
| D7.8 | SKIPPED | Re-read spaces input/error tests and wheel errors. No exhaustive per-function/variant matrix yet (F7). |
| D7.9 | yes | error rows: determinant overflow 1, solve singular 9, inverse Singular 5, least_squares RankDeficient 1; 1 by 1 and rectangular rows in the generators |
| D7.10 | see last section | gate result below |


## Gate

The prescribed local-TMPDIR/local-cache command exits 1 at the unpacked package test (F9).
The last line is `FAILED: tests of the unpacked package`; all preceding workspace tests pass.
`env -u TMPDIR XDG_CACHE_HOME="$PWD/target/sverif-cache" bash tools/gate.sh` exits 0.
Its last line is `GATE GREEN`. It ran 88 unpacked-package tests and all binding steps.
The Windows XLL harness reports 187 checks and 0 failures. D7.10 is yes for this invocation;
the prescribed local-TMPDIR invocation remains a failure (F9).
The recheck changes no implementation path relative to the supplied merge d3de992.
Against the specified base, protected changes in src/ and spec/ are inherited from that merge; they are not edits made by this row.

SVERIF: C 2026-12-26 78f8d05a4d8969fe9dfff3866abca2f1d58a3ed2
