# SVERIF-2 report: ricemath-linalg-small 0.1

Base commit 2916a9a. Date 2026-12-26. Oracle: route O only (Python `Fraction` and Leibniz sums of
`tools/oracle/gen_fixtures.py`). The crate has no float function, so every comparison is exact
equality. Fresh points: `tests/sverif/generated/fresh_points.tsv` (made by
`tools/sverif/fresh_points.py`; 487 rows, none equal to a fixture input).

## Grade: C

## Findings

| id | grade | statements | proof |
|---|---|---|---|
| F1 | C | D3.14, D3.15, D2.1 | `determinant` of diag(2^40, 2^40, 2^40) (oracle 2^120) gives `Overflow`; so do diag(2^62, 2^62, 4) (oracle 2^126) and a 5 by 5 matrix with entries below 10^6 (oracle 96118825170317280057137916821). Spec says `Overflow` when a product of two minors does not fit, so the error is documented, but it comes about 9 orders of magnitude before the result does. Tests: `f1_*` in tests/sverif.rs. |
| F2 | C | D2.3, D3.4 | `solve` of a 2 by 2 system with entries near 4e18 and b = -36,-41: oracle denominator 1775680613679157504918945417408375243 (fits), numerators -1343823804290399435, -15971943884220228763; the code gives `Overflow`. Test: `f2_solve_overflows_before_the_result_does`. |
| F3 | C | D2.7, D3.4 | `rank` of a 5 by 5 matrix with entries below 10^6 and rank 5 gives `Overflow`. Test: `f3_rank_overflows_for_a_full_rank_5_by_5`. The same early overflow is likely in `rref`, `adjugate` and `characteristic_polynomial` (the replay tests accept `Overflow` for a matrix of 2 by 2 or more with an entry above 1000, so these are not proved). |
| F4 | B | D3.9, D3.10 | `Error::Write` is never built: `grep -rn 'Error::Write' src` has no hit. The variant is public and mapped in Go, Python and wasm, but no public call can return it. Not documented as unreachable. |
| F5 | B | D5.2, D5.4, D5.8, D5.19, D5.12 | Binding replay gaps. C: `capi/tests/spaces.rs` replays 2 of the 18 `rm_python_*` functions (`inverse`, `rank_nullity`); the other 16 have no C test. Python: `python/tests/test_package.py::test_fixtures` reads values.tsv only, not spaces.tsv, and no test calls the 18 inverse and spaces functions for a value; its `test_coverage` checks signature and doc only. Go pure and wasm cover the 24 functions. Go cgo has 6 functions on the base (not a finding, D5.13). The C names use the prefix `rm_python_` for the 18 functions (API doc finding, not a failure). |
| F6 | B | D6.9, D1.9, D6.5 | Docs. CHANGELOG.md names 8 of the 24 functions (the 16 inverse and spaces functions are missing). spec/inverse.yaml and spec/spaces.yaml write `Ratio` where the code says `Fraction`. The statement "exact integer; no float" is in the module docs of src/inverse.rs and src/spaces.rs only, not in the doc of the functions. |
| F7 | B | all SKIPPED rows | See the SKIPPED list below. |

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

## Tools that were missing

- `cargo public-api`: not installed. The `pub use` and `pub mod` lines of src/lib.rs and `grep 'pub fn'` were used.
- Upstream code (route X): none exists (PROVENANCE.md: no upstream code is ported); the upstream column is `-`.
- mpmath is used only for the version in the first line of the tsv (values are exact).
- Python package, Go tests and Node tests of the bindings were not run by this row (see SKIPPED); the gate runs them where its tools exist.

## SKIPPED statements (finding F7)

D5.7, D5.12, D5.14, D5.16 (run), D5.17 (run), D5.20: bindings were read, not run, outside the gate; the Python package cannot be imported from the source tree (packaged C library missing). D6.1 count of examples per `pub fn`: left to the gate doc tests. Coverage (`cargo llvm-cov`): SKIPPED for time; coverage is not correctness evidence. D7.3: names of tests were not read.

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
| D1.9 | no | spec/inverse.yaml:15 and spec/spaces.yaml:15 say `Ratio`; the code says `Fraction` (F6). All 8 specs have `status: implemented` |
| D1.10 | yes | `grep -rnE 'todo!\|unimplemented!\|panic!' src/` has no hit; no `status: planned` |
| D1.11 | yes | src/error.rs:5-36: six variants, `non_exhaustive`, Copy, Eq, Display |
| D1.12 | yes | `cargo tree -e normal --offline`: only ricemath-core (num_core) and its libm; `#![no_std]` src/lib.rs:18 |
| D2.1 | yes | tests/sverif.rs `determinant_fresh_points` (92 rows); early Overflow is F1 |
| D2.2 | yes | `empty_matrix_cases` |
| D2.3 | yes | `solve_fresh_points` (69 rows); early Overflow is F2 |
| D2.4 | yes | `solve_fresh_points` compares the reduced denominator with the oracle; `properties_det_adjugate_charpoly_inverse` |
| D2.5 | yes | `adjugate_and_characteristic_polynomial_fresh_points` (51 rows) |
| D2.6 | yes | same test (49 rows); `properties_det_adjugate_charpoly_inverse` checks Cayley-Hamilton and the last coefficient |
| D2.7 | yes | `rank_rref_fresh_points` (113 rows); early Overflow is F3 |
| D2.8 | yes | same test (113 rows): value, rank as return value |
| D2.9 | yes | `properties_det_adjugate_charpoly_inverse`: inverse times det equals adjugate (inverse and adjugate are by different methods); oracle fresh rows for `inverse` not drawn |
| D2.10 | yes | `matrix_power_edges` (powers 0, 1, -1 singular, i64::MIN); powers 0 to 12 not run: SKIPPED part |
| D2.11 | SKIPPED | fresh points for trace, transpose, multiply, identity, is_symmetric were not drawn; existing tests/spaces.rs fixtures and doc tests only |
| D2.12 | SKIPPED | no fresh Sylvester points |
| D2.13 | yes | `properties_spaces`: A times each null vector is 0 and rank + nullity = columns |
| D2.14 | SKIPPED | no fresh points for column and row space |
| D2.15 | yes | `properties_spaces` (nullity = columns - rank) |
| D2.16 | SKIPPED | no fresh least-squares points |
| D2.17 | SKIPPED | `GeneralSolution` has `Inconsistent` and `Solution {nullity}` (src/spaces.rs:322-330, read); no fresh points |
| D2.18 | SKIPPED | no fresh points |
| D2.19 | SKIPPED | no fresh points |
| D2.20 | yes | `rank_rref_fresh_points` compares `Fraction` values, which `Fraction::new` reduces |
| D3.1 | yes | `length_errors_name_argument_and_counts` (0, one too few, one too many; 6 functions) |
| D3.2 | yes | `length_errors_for_work_and_out_slices` and `_2`: one short fails, exact works (determinant, adjugate, solve, characteristic_polynomial, rank, rref); inverse, matrix_power, solve_general sizes SKIPPED |
| D3.3 | yes | `length_errors_name_argument_and_counts` matches name "a", expected 4 and found |
| D3.4 | yes | `extreme_entries_never_panic_and_never_lie`: i64::MAX/MIN on 9 functions, n 1 to 4, no panic; 625 2 by 2 determinants exact or `Overflow`. Overflow comes early: F1 to F3 |
| D3.5 | yes | `dimension_product_overflow` |
| D3.6 | yes | `singular_and_rank_deficient_errors`: zero matrix and equal rows for solve and inverse |
| D3.7 | yes | `empty_matrix_cases`: n = 0 gives `InvalidInput` in inverse and matrix_power; determinant 1 and polynomial [1] for n = 0; spaces functions SKIPPED |
| D3.8 | yes | `singular_and_rank_deficient_errors`: least_squares_exact and projection_matrix give `RankDeficient` |
| D3.9 | no | F4: `Error::Write` is never built in src/ |
| D3.10 | no | F4: five of six variants are reachable |
| D3.11 | yes | `solve_fresh_points` keeps a sentinel in `out` on `Singular`; the doc of solve says "out is unchanged" (src/solve.rs:19); other functions not checked |
| D3.12 | yes | `extreme_entries_never_panic_and_never_lie`, `dimension_product_overflow`, `empty_matrix_cases` (dimensions 0 and usize::MAX) |
| D3.13 | yes | `empty_matrix_cases`: rank 0 and rref 0 |
| D3.14 | no | F1 to F3: exact answer or Overflow holds (never a wrong value in 487 rows), but Overflow comes early |
| D3.15 | no | F1: 2^126 gives Overflow; `determinant_at_the_i128_boundary` shows 2^127 gives Overflow and 2^90 is exact |
| D3.16 | yes | `matrix_power_edges` |
| D3.17 | SKIPPED | multiply with 0 in dims not tested here |
| D3.18 | yes | 1 by 1 rows in `fresh_points.tsv` for determinant, adjugate, polynomial, rank, rref, solve |
| D4.1 | yes | tests/solve.rs `properties_for_sizes_up_to_seven` (existing) and the adjugate check of `properties_det_adjugate_charpoly_inverse` |
| D4.2 | yes | `properties_det_adjugate_charpoly_inverse`: det(AB) = det(A) det(B), n 1 to 4. Transpose, scaling and row swap SKIPPED |
| D4.3 | yes | same test, n 1 to 4 (n up to 7 SKIPPED) |
| D4.4 | yes | same test: last coefficient is (-1)^n det |
| D4.5 | yes | `properties_spaces` (A times null vector is 0); gcd 1 of `nullspace_integer` SKIPPED |
| D4.6 | yes | `properties_spaces`: rank + nullity = columns. rank(A') SKIPPED |
| D4.7 | yes | `solve_fresh_points` against the oracle |
| D4.8 | yes | inverse times det = adjugate; inverse of inverse SKIPPED |
| D4.9 | SKIPPED | not run |
| D4.10 | SKIPPED | not run |
| D4.11 | SKIPPED | not run |
| D4.12 | SKIPPED | not run |
| D4.13 | SKIPPED | not run |
| D4.14 | SKIPPED | not run |
| D4.15 | SKIPPED | not run |
| D4.16 | SKIPPED | not run |
| D5.1 | yes | header: rm_linalgsmall_ determinant, solve, adjugate, rank, rref, characteristic_polynomial |
| D5.2 | yes | header has the 18 `rm_python_*` names; the prefix is an API doc finding (F5) |
| D5.3 | SKIPPED | status mapping read in python/pyrmathlinalgsmall/_native.py (Overflow is status 3); the C program was not run |
| D5.4 | yes | `capi/tests/boundary.rs` and the gate C replay; see F5 for the gaps of the 18 others |
| D5.5 | yes | `grep -c '^export function' wasm/js/index.d.ts` gives 25 (24 + init) |
| D5.6 | SKIPPED | d.ts read; the Node script was not run here |
| D5.7 | SKIPPED | see F7 |
| D5.8 | yes | wasm/tests/spaces_replay.mjs and package.mjs exist; run by the gate |
| D5.9 | yes | `grep -hn '^func [A-Z]' go/*.go`: 70 exported funcs (24 functions, types and helpers) |
| D5.10 | yes | go/go.mod has no `require`; `ls go/go.sum` fails |
| D5.11 | yes | go/errors.go: `Err*` values and error types for the six variants (24 hits) |
| D5.12 | SKIPPED | go tests not run by this row |
| D5.13 | yes | `grep -hn '^func [A-Z]' go/cgo/*.go` gives 13 (6 functions plus helpers); no finding |
| D5.14 | SKIPPED | see F7 |
| D5.15 | yes | `__all__` has 26 names (read) |
| D5.16 | SKIPPED | see F7 |
| D5.17 | SKIPPED | `_native.py:181-187` read; not run |
| D5.18 | SKIPPED | not read |
| D5.19 | no | F5: Python replays values.tsv only |
| D5.20 | SKIPPED | see F7 |
| D5.21 | yes | present directories: ada, cobol, csharp, excel, excel-xll, fortran, java, matlab, perl, r (counts of functions not made: SKIPPED) |
| D6.1 | SKIPPED | the gate runs `cargo test --doc`; the count per function was not made |
| D6.2 | SKIPPED | read of 3 docs only (determinant, solve, characteristic_polynomial): range stated, no unit line |
| D6.3 | yes | the gate step `tools/bibliography.py --check` (see the gate result) |
| D6.4 | yes | docs/missing-citations.txt lists determinant, rank, solve, characteristic_polynomial, is_positive_definite_exact |
| D6.5 | no | F6 |
| D6.6 | yes | determinant doc "# Errors" names Length and Overflow (read); the other functions SKIPPED |
| D6.7 | yes | `grep -rn 'unsafe' src` only `forbid(unsafe_code)`; capi/src: 53 `unsafe {` blocks, 53 SAFETY comments |
| D6.8 | SKIPPED | not compared |
| D6.9 | no | F6 |
| D7.1 | yes | tests/fixtures/MANIFEST names both generators; `grep -rn 'ricemath' tools/oracle/*.py` has no hit |
| D7.2 | yes | gen_fixtures.py: Leibniz and `Fraction`; the crate: Bareiss and Faddeev-LeVerrier |
| D7.3 | SKIPPED | test names not read |
| D7.4 | yes | `grep -rn 'abs_diff\|epsilon\|tol' tests/*.rs` has no hit outside this file |
| D7.5 | yes | all `#[ignore]` of this row carry a reason; no other `#[ignore]` in tests/ or src/ |
| D7.6 | yes | values.tsv rows: determinant 82, solve 81, rank 101, rref 101, adjugate 68, characteristic_polynomial 68 |
| D7.7 | yes | the five test files exist |
| D7.8 | SKIPPED | not read per function |
| D7.9 | yes | error rows: determinant overflow 1, solve singular 9, inverse Singular 5, least_squares RankDeficient 1; 1 by 1 and rectangular rows in the generators |
| D7.10 | see last section | gate result below |

## Gate

`bash tools/gate.sh` exits 0 and its last line is `GATE GREEN` (D7.10: yes). The gate also ran the
bibliography check (D6.3), the doc tests and the binding steps present on the base. The suggested
run-local `TMPDIR` inside the repository makes the gate step "unpack the crate" fail (cargo sees the
unpacked package inside the workspace), so the gate was run with only `XDG_CACHE_HOME` local.

SVERIF: C 2026-12-26 2916a9a
