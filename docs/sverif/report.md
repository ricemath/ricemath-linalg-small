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
| F7 | B | open | Remaining SKIPPED cells include missing fresh spaces points, full property coverage, binding fresh agreement and the arithmetic-error and buffer-site gaps recorded below. Tools are now available; absence of a test is no longer blamed on missing mpmath or an unbuilt wheel. |
| F8 | B | closed | D6.6: all four helper error docs now name shape Overflow in usize. `helper_dimension_overflows_are_errors` and `helper_error_docs_include_shape_overflow` pass. No arithmetic or signature changed. |
| F9 | B | open | Local-TMPDIR gate exits 1: current package believes it is in a workspace when it is not; final line FAILED: tests of the unpacked package. The same limitation was recorded before this recheck. |

`cargo test --offline --test sverif`: 32 passed, 0 failed, 1 ignored after the documentation audit.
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
| D6.2 | yes | The per-function audit below gives units, integer ranges, zero-dimension rules, buffer sizes and method references for all 24 functions. Source gaps remain explicit. `public_function_doc_inventory` passes; 25 doctests pass. |
| D6.3 | yes | the gate step `tools/bibliography.py --check` (see the gate result) |
| D6.4 | yes | docs/missing-citations.txt lists determinant, rank, solve, characteristic_polynomial, is_positive_definite_exact |
| D6.5 | yes | All 18 inverse/spaces function docs now state exact integer; no float. Other six functions describe integer or rational results. |
| D6.6 | yes | The error matrix below lists every reachable variant and exact inherited contracts. F8 helper docs and the determinant error link are fixed. `public_function_shape_and_length_error_audit` passes for all 24 functions. |
| D6.7 | yes | `grep -rn 'unsafe' src` only `forbid(unsafe_code)`; capi/src: 53 `unsafe {` blocks, 53 SAFETY comments |
| D6.8 | yes | Read all eight range_note entries against src checks: inverse 2*n*n, power 5*n*n, solve_general rows*(columns+1); six core sizes match focused length tests. |
| D6.9 | yes | Name inventory command: README and CHANGELOG: all 24 functions named; `changelog_names_all_24_functions` passes. |
| D7.1 | yes | tests/fixtures/MANIFEST names both generators; `grep -rn 'ricemath' tools/oracle/*.py` has no hit |
| D7.2 | yes | gen_fixtures.py: Leibniz and `Fraction`; the crate: Bareiss and Faddeev-LeVerrier |
| D7.3 | audited; gaps recorded | The per-function value-evidence table below distinguishes fresh oracle, fixture, algebraic and hand-derived expectations. It does not count crate output as an oracle. Exact missing coverage is recorded below. |
| D7.4 | yes | `grep -rn 'abs_diff\|epsilon\|tol' tests/*.rs` has no hit outside this file |
| D7.5 | yes | One ignored SVERIF regression names open F3; original five finding regressions are active and pass. |
| D7.6 | yes | values.tsv rows: determinant 82, solve 81, rank 101, rref 101, adjugate 68, characteristic_polynomial 68 |
| D7.7 | yes | the five test files exist |
| D7.8 | audited; gaps recorded | The per-function error matrix below names independent tests for each reachable variant or an exact unresolved gap. All 24 functions have Length and shape Overflow coverage. Arithmetic paths and buffer sites have separate gap notes. |
| D7.9 | yes | error rows: determinant overflow 1, solve singular 9, inverse Singular 5, least_squares RankDeficient 1; 1 by 1 and rectangular rows in the generators |
| D7.10 | see last section | gate result below |


## Historical recheck gate

The prescribed local-TMPDIR/local-cache command exits 1 at the unpacked package test (F9).
The last line is `FAILED: tests of the unpacked package`; all preceding workspace tests pass.
`env -u TMPDIR XDG_CACHE_HOME="$PWD/target/sverif-cache" bash tools/gate.sh` exits 0.
Its last line is `GATE GREEN`. It ran 88 unpacked-package tests and all binding steps.
The Windows XLL harness reports 187 checks and 0 failures. D7.10 is yes for this invocation;
the prescribed local-TMPDIR invocation remains a failure (F9).
The recheck changes no implementation path relative to the supplied merge d3de992.
Against the specified base, protected changes in src/ and spec/ are inherited from that merge; they are not edits made by this row.

SVERIF: C 2026-12-26 78f8d05a4d8969fe9dfff3866abca2f1d58a3ed2


## Per-function range and error audit

This audit covers D6.2, D6.6, D7.3 and D7.8. It supplements the source comments.
It changes no signature, arithmetic, fixture, or ignored-test marker.
F7 stays open for the gaps named here and for its other verification work.
F3 and its existing ignored test are outside this documentation row.

### Units, range and references

All entries have no physical unit. Dimensions, ranks, nullities and buffer lengths
count items. Dimensions and counts use `usize`, from 0 through `usize::MAX`.
`I` means an integer input in `i64::MIN..=i64::MAX` with no physical unit.
`Z` means an integer result in `i128::MIN..=i128::MAX` with no physical unit.
`Q` means a reduced exact fraction with no physical unit. Its numerator is in
`i128::MIN..=i128::MAX`; its denominator is in `1..=i128::MAX`.
`C` means an item count in `usize`. `B` means a Boolean.
These definitions apply separately to each row below, including vector inputs.
No float tolerance applies. An intermediate value can overflow before the result.
There is no promise that every input with a representable final answer succeeds.

All size expressions below must fit in `usize`. Input matrix lengths are exact.
Work and output buffer lengths are lower bounds; extra items are not required.
Write `r = rows`, `c = columns`, `s = rank`, and `v = c - s`.
A square shape has `n * n` entries. A rectangular shape has `r * c` entries.
The reference in each row is the local definition or derivation used for the audit.
It is not a claim that an external source was read. The existing bibliography
records source gaps for determinant, rank, solve, characteristic_polynomial and
is_positive_definite_exact. This audit does not close those citation gaps.

| function | units and representation | valid range and buffer lengths | method reference |
|---|---|---|---|
| determinant | I to Z | n >= 0; work n*n; n=0 returns 1 | [determinant](../methods/determinant.md#determinant) |
| solve | I matrix and I right side to Z numerators and positive Z denominator | n >= 0; b n; work n*(n+1); out n; n=0 returns denominator 1 | [solve](../methods/solve.md#solve) |
| adjugate | I to Z matrix | n >= 0; work n*n; out n*n; n=0 has empty output | [adjugate](../methods/solve.md#adjugate) |
| rank | I to C <= min(r,c) | r,c >= 0; work r*c; a zero side gives 0 | [rank](../methods/echelon.md#rank) |
| rref | I to Q matrix and C <= min(r,c) | r,c >= 0; out r*c; a zero side gives rank 0 | [rref](../methods/echelon.md#rref) |
| characteristic_polynomial | I to Z coefficients | n >= 0; work 2*n*n; out n+1; n=0 gives [1] | [characteristic_polynomial](../methods/polynomial.md#characteristic_polynomial) |
| inverse | I to Q matrix | n > 0; work 2*n*n; out n*n; matrix must be nonsingular | [inverse](../methods/inverse.md#inverse) |
| inverse_with_determinant | I to Q matrix and Z determinant | inverse limits; det_work n*n; inverse is computed first | [inverse_with_determinant](../methods/inverse.md#inverse_with_determinant) |
| matrix_power | I matrix and I exponent to Q matrix | n > 0; work 5*n*n; out n*n; all i64 exponents; negative power needs nonsingular A | [matrix_power](../methods/inverse.md#matrix_power) |
| trace | I to Z | n >= 0; empty trace 0; no work buffer | [trace](../methods/inverse.md#trace) |
| transpose | I to I matrix | r,c >= 0; out r*c; zero sides allowed | [transpose](../methods/inverse.md#transpose) |
| multiply | I matrices to Z matrix | r,k,c >= 0; a r*k; b k*c; out r*c; k=0 fills zeros | [multiply](../methods/inverse.md#multiply) |
| identity | C dimension to I matrix with entries 0 or 1 | n >= 0; out n*n; n=0 writes nothing | [identity](../methods/inverse.md#identity) |
| is_symmetric | I to B | n >= 0; empty matrix gives true | [is_symmetric](../methods/inverse.md#is_symmetric) |
| is_positive_definite_exact | I to B | n > 0; work n*n for symmetric input; asymmetric input returns false before work length check | [is_positive_definite_exact](../methods/inverse.md#is_positive_definite_exact) |
| nullspace | I to Q vectors and C nullity | r,c > 0; work r*c; out v*c | [nullspace](../methods/spaces.md#nullspace) |
| nullspace_integer | I to Z vectors and C nullity | r,c > 0; work r*c; out v*c; each vector primitive, free entry positive; LCM and scaled entries must fit Z | [nullspace_integer](../methods/spaces.md#nullspace_integer) |
| column_space | I to I vectors and C rank | r,c > 0; work r*c; out s*r | [column_space](../methods/spaces.md#column_space) |
| row_space | I to Q vectors and C rank | r,c > 0; work r*c; out s*c | [row_space](../methods/spaces.md#row_space) |
| rank_nullity | I to two C values | r,c >= 0; work r*c; a zero side gives (0,c); inherits rank | [rank_nullity](../methods/spaces.md#rank_nullity) |
| solve_general | I matrix and I right side to Q vectors and C nullity, or Inconsistent | r,c > 0; b r; work r*(c+1); particular c; out v*c on consistent input | [solve_general](../methods/spaces.md#solve_general) |
| least_squares_exact | I matrix and I right side to Q vector | r,c > 0; full column rank; b r; gram c*c+c in I; work c*(c+2) in Z; out c; Gram matrix and right side must fit I | [least_squares_exact](../methods/spaces.md#least_squares_exact) |
| residual_exact | I matrix, I right side and Q solution to Q residual and Q squared norm | r,c >= 0; b r; x c; out r; no work buffer | [residual_exact](../methods/spaces.md#residual_exact) |
| projection_matrix | I to Q matrix | r,c > 0; full column rank; gram c*c in I; work 3*c*c+r*c in Q; out r*r; Gram matrix must fit I | [projection_matrix](../methods/spaces.md#projection_matrix) |

### Independent value expectations

Test identifiers without a file prefix are in `tests/sverif.rs`.
The oracle in fresh-point and fixture tests is generated outside the crate.
A hand-value test uses a stated small exact example. A property test uses an
algebraic identity. Neither one is a fresh oracle replay.

| function | independent value evidence | exact remaining value gap |
|---|---|---|
| determinant | determinant_fresh_points; determinant_transpose_scale_swap_and_rank_properties | exact i128::MAX result absent; see D3.15 |
| solve | solve_fresh_points | none for the audited exact comparisons |
| adjugate | adjugate_and_characteristic_polynomial_fresh_points | large entries can use early_overflow_ok; not a complete success assertion |
| rank | rank_rref_fresh_points | large entries can use early_overflow_ok |
| rref | rank_rref_fresh_points | large entries can use early_overflow_ok; strict F3 regression remains open |
| characteristic_polynomial | adjugate_and_characteristic_polynomial_fresh_points | large entries can use early_overflow_ok |
| inverse | inverse_and_matrix_helpers_fresh_points | inverse-of-inverse property missing |
| inverse_with_determinant | doctest in src/inverse.rs; tests/spaces.rs::inverse_hand_values | no fresh combined inverse and determinant replay |
| matrix_power | matrix_power_edges; tests/spaces.rs::matrix_power_values | no fresh oracle powers 0 through 12 |
| trace | inverse_and_matrix_helpers_fresh_points | none for the audited exact comparisons |
| transpose | inverse_and_matrix_helpers_fresh_points | none for the audited exact comparisons |
| multiply | multiply_zero_dimensions_and_length_errors; tests/spaces.rs::small_helpers | no fresh oracle product replay |
| identity | matrix_power_edges; tests/spaces.rs::small_helpers | no fresh oracle identity replay |
| is_symmetric | inverse_and_matrix_helpers_fresh_points | none for the audited exact comparisons |
| is_positive_definite_exact | inverse_and_matrix_helpers_fresh_points | source citation gap remains |
| nullspace | properties_spaces; tests/spaces.rs::nullspace_fixtures_rank_and_orthogonality | full fresh basis replay missing |
| nullspace_integer | tests/spaces.rs::nullspace_hand_values_and_integer_form | no gcd assertion for every returned fixture vector |
| column_space | tests/spaces.rs::column_and_row_space_hand_values | no fresh oracle basis replay |
| row_space | tests/spaces.rs::column_and_row_space_hand_values | no fresh oracle basis replay |
| rank_nullity | properties_spaces; tests/spaces.rs::nullspace_fixtures_rank_and_orthogonality | full fresh spaces replay missing |
| solve_general | tests/spaces.rs::solve_general_hand_values | no fresh consistent and inconsistent replay |
| least_squares_exact | tests/spaces.rs::least_squares_fixtures | no fresh replay or alternative-solution squared-norm comparison |
| residual_exact | tests/spaces.rs::least_squares_hand_values_and_residual | no fresh residual and squared-norm replay |
| projection_matrix | tests/spaces.rs::projection_matrix_is_idempotent | no fresh combined symmetry, idempotence and P*A=A test |

### Reachable errors and independent error expectations

`S` names `tests/sverif.rs::public_function_shape_and_length_error_audit`.
For each of the 24 functions, it calls empty buffers at dimension 1 and at
`usize::MAX`. It independently expects `Length` and shape `Overflow`, respectively.
These are strict variant checks. It does not obtain an expectation from the crate.
The four F8 helpers also have exact error checks in
`helper_dimension_overflows_are_errors`. Their `Overflow.function` is `inverse`,
as in the existing implementation. The doc regression first failed on the base
comment for trace, then passed after all four comments were corrected.

Each error below is a reachable variant. No other variant is promised by that row.
A test for a variant is not proof of each site that can return that variant.
`GAP` marks an exact unresolved error-test gap, not an allowed substitute result.
All functions have `Length` and `Overflow` via S. The table names additional
variants and error inheritance, even where spec/inverse.yaml and spec/spaces.yaml
use a single range_note for several functions.

| function | Length evidence | Overflow evidence and exact gaps | other reachable errors and evidence |
|---|---|---|---|
| determinant | S; length_errors_for_work_and_out_slices | S; determinant_at_the_i128_boundary rejects 2^127 | none |
| solve | S; length_errors_for_work_and_out_slices | S; GAP: no dedicated arithmetic Overflow variant assertion in SVERIF for solve | Singular: singular_and_rank_deficient_errors |
| adjugate | S; length_errors_for_work_and_out_slices | S; GAP: no dedicated overflowing cofactor assertion in SVERIF | none |
| rank | S; length_errors_for_work_and_out_slices_2 | S; GAP: no dedicated out-of-i128 minor assertion in SVERIF | none |
| rref | S; length_errors_for_work_and_out_slices_2 | S; GAP: no active strict arithmetic Overflow assertion in SVERIF; ignored F3 expects success and is not evidence | none |
| characteristic_polynomial | S; length_errors_for_work_and_out_slices_2 | S; GAP: no dedicated arithmetic coefficient Overflow assertion in SVERIF | none |
| inverse | S; tests/spaces.rs::inverse_input_rules | S; GAP: no dedicated rational-operation Overflow assertion | InvalidInput: tests/spaces.rs::inverse_input_rules; Singular: singular_and_rank_deficient_errors |
| inverse_with_determinant | S; GAP: det_work Length path not directly tested | S; GAP: determinant Overflow after a successful inverse not directly tested | inherits inverse and determinant in that order; GAP: no direct InvalidInput or Singular assertion for this wrapper |
| matrix_power | S; tests/spaces.rs::matrix_power_values | S; tests/spaces.rs::matrix_power_values rejects diagonal 2 to power 200 | InvalidInput: empty_matrix_cases; Singular: matrix_power_edges |
| trace | S | S; checked-sum Overflow is defensive and cannot occur for a valid stored i64 square matrix | none |
| transpose | S | S; only shape overflow is reachable for validated buffers | none |
| multiply | S; multiply_zero_dimensions_and_length_errors | S; GAP: no strict sum Overflow assertion for three i64::MAX products | none |
| identity | S | S; only shape overflow is reachable for validated buffers | none |
| is_symmetric | S | S; only shape overflow is reachable for validated input | none |
| is_positive_definite_exact | S; tests/spaces.rs::positive_definite_hand_values_and_fixtures | S; GAP: no dedicated elimination Overflow assertion | InvalidInput: tests/spaces.rs::positive_definite_hand_values_and_fixtures |
| nullspace | S; tests/spaces.rs::nullspace_input_rules | S; GAP: no dedicated rational-operation or negation Overflow assertion | InvalidInput: tests/spaces.rs::nullspace_input_rules |
| nullspace_integer | S | S; GAP: no dedicated LCM or scaled-entry Overflow assertion | inherits nullspace variants; GAP: no direct InvalidInput assertion for this wrapper |
| column_space | S | S; GAP: no dedicated inherited rref arithmetic Overflow assertion | inherits nullspace variants; GAP: no direct InvalidInput assertion |
| row_space | S | S; GAP: no dedicated inherited rref arithmetic Overflow assertion | inherits nullspace variants; GAP: no direct InvalidInput assertion |
| rank_nullity | S | S; GAP: no dedicated inherited rank arithmetic Overflow assertion | inherits rank; no InvalidInput for zero sides |
| solve_general | S; tests/spaces.rs::solve_general_hand_values checks b | S; GAP: no dedicated augmented-reduction Overflow assertion | InvalidInput: tests/spaces.rs::solve_general_hand_values; inconsistency is a successful enum result, not Singular |
| least_squares_exact | S; tests/spaces.rs::least_squares_hand_values_and_residual checks b | S; GAP: no dedicated i64 Gram narrowing or solve arithmetic Overflow assertion | InvalidInput: tests/spaces.rs::least_squares_hand_values_and_residual; RankDeficient: singular_and_rank_deficient_errors; solve Singular is converted |
| residual_exact | S | S; GAP: no dedicated residual product or squared-norm Overflow assertion | none; zero sides are valid |
| projection_matrix | S | S; GAP: no dedicated i64 Gram narrowing or fraction-product Overflow assertion | RankDeficient: singular_and_rank_deficient_errors; GAP: no direct InvalidInput assertion; inverse Singular is converted |

Buffer-site gap: S proves one Length path per function. Except where separate
buffer tests are named, it does not prove every wrong input, short work, or short
output buffer path. In particular, transpose, multiply, identity, is_symmetric,
nullspace_integer, column_space, row_space, rank_nullity, solve_general,
least_squares_exact, residual_exact and projection_matrix lack a complete
per-buffer boundary matrix in SVERIF. This remains F7 verification work.
The same limit applies to inverse_with_determinant and matrix_power.
Shape evidence does not establish coverage of every overflowing size expression.

The shared inverse range_note lists InvalidInput and Singular only for the
functions that can return them. The shared spaces range_note lists InvalidInput
only for the nonempty-matrix functions and RankDeficient only for fitting and
projection. No function returns Write in release 0.1. Neither Write nor a
Singular converted to RankDeficient is an unresolved reachable error in this audit.

### Documentation audit validation

`cargo test --offline --test sverif`: 32 passed, 0 failed, 1 existing ignored F3 test.
The three new active audit tests pass. The F8 dimension test now checks the exact
error value for all four helpers. `cargo test --offline --test spaces`: 14 passed.
`cargo test --offline --doc`: 25 passed. Workspace Clippy and bibliography checks pass.

`env -u TMPDIR XDG_CACHE_HOME="$PWD/target/sverif-cache" bash tools/gate.sh`
exits 0. Its last line is `GATE GREEN`. The gate includes warning-free cargo doc,
workspace tests, unpacked-package tests, no_std and all binding checks.
The XLL harness reports 187 checks and 0 failures.
The invocation uses the same temporary-directory adjustment as the successful
historical recheck. It does not change the gate or close the historical F9 issue.
The source diff changes only comments and blank lines in src/inverse.rs.
