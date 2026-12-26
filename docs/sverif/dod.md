SVERIF definitions of done, written from the inputs only, 2026-12-26, base 2916a9a

## Input limits

Read: PLAN.md, every file of spec/ (8 files), PROVENANCE.md, AGENTS.md section 1 to 2, the `pub use` and `pub mod` lines of src/lib.rs, the `pub fn`, `pub enum` and `pub struct` lines of src/*.rs, the declarations of capi/include/ricemath_linalg_small.h, `^func [A-Z]` lines of go/*.go and go/cgo/, wasm/js/index.d.ts, and the `def` lines and `__all__` of python/pyrmathlinalgsmall/__init__.py.
Not read: bodies of functions, tests, tools/oracle/, fixture contents.
Upstream: SKIPPED: no network fetch was tried. PROVENANCE.md says no upstream code is ported (methods: Bareiss 1968, Faddeev-LeVerrier, Gauss-Jordan; `read: none` or `via`). The crate has no upstream module, so route X (upstream agreement) does not apply. The pinned ricemath-roots sources in PROVENANCE.md are a CI template and a licence only. SVERIF-2 uses route O (the oracle, Python `Fraction` and Leibniz sums) only.
The crate is integer and exact: there are no float functions, no f32/f64 pair, and no tolerance. Every comparison is exact equality. The classes D2 and D6 are adapted to this (see D6.5).
Note: spec/spaces.yaml and spec/inverse.yaml name the type `Ratio`; PLAN.md and src/lib.rs name `Fraction` with `Ratio` a deprecated alias. See D1.9.

Check keys: O = fresh oracle point not in tests/fixtures/ (Python `fractions.Fraction` elimination, Leibniz sum); P = property test; C = command; R = read of the named lines.

## Statements

| id | statement | input | check |
|---|---|---|---|
| D1.1 | Each function of the PLAN.md list exists as `pub` with the spec signature: determinant, solve, adjugate, rank, rref, characteristic_polynomial. | PLAN.md:11-16; spec/determinant, solve, adjugate, rank, rref, characteristic_polynomial `signatures` | R: `grep -n 'pub fn' src/*.rs` and compare each signature |
| D1.2 | Each function of spec/inverse.yaml exists with the spec signature: inverse, inverse_with_determinant, matrix_power, trace, transpose, multiply, identity, is_symmetric, is_positive_definite_exact (9). | spec/inverse.yaml `signatures` | R: `grep -n 'pub fn' src/inverse.rs` |
| D1.3 | Each function of spec/spaces.yaml exists with the spec signature: nullspace, nullspace_integer, column_space, row_space, rank_nullity, solve_general, least_squares_exact, residual_exact, projection_matrix (9). | spec/spaces.yaml `signatures` | R: `grep -n 'pub fn' src/spaces.rs` |
| D1.4 | The public type `GeneralSolution` exists, and the type `Fraction` and the alias `Ratio` exist and are reachable from the crate root. | spec/spaces.yaml `signatures`; PLAN.md:13; src/lib.rs `pub use` | C: `cargo doc` item list, or a one-line `use` in an example |
| D1.5 | Every function of D1.1 to D1.3 (24 in all) is reachable from the crate root or from a public module, and the PLAN.md list and the spec list name the same functions (names in PLAN.md Functions that are in no spec, or the reverse, are findings). | PLAN.md:8-17; spec/*.yaml `functions` | R: compare lists |
| D1.6 | The crate has no float function, so no f32/f64 pair is required. The PLAN.md sentence on a "sealed trait `Float`" does not apply to any function; any such trait or function in src/ is a doc finding. | PLAN.md:19-20 | C: `grep -n 'Float\|f32\|f64' src/*.rs` |
| D1.7 | Upstream: the crate has no upstream module. PROVENANCE.md: "No upstream code is ported". No upstream public function can be missing, and none is in or out of scope. | PROVENANCE.md:3 | R |
| D1.8 | The items not in 0.1 are named in PLAN.md "Limits of the scope": Hermite and Smith normal forms, integer kernel (in ricemath-expmath), float determinant and float solve (in ricemath-finite-math), big integers. None of them is in src/. | PLAN.md:20 | C: `grep -rn 'hermite\|smith\|bigint' -i src/` has no function |
| D1.9 | Each spec status is `implemented` and each spec names the same type for the exact fraction as lib.rs. A spec that says `Ratio` where the code says `Fraction` is a doc finding. | spec/*.yaml `status`, `types`; src/lib.rs | C: `grep -n '^status' spec/*.yaml`; R |
| D1.10 | No `todo!`, `unimplemented!`, stub error or `status: planned` remains. | AGENTS.md section 4.3; spec `status` | C: `grep -rn 'todo!\|unimplemented!\|status: planned' src spec capi wasm go python` |
| D1.11 | `Error` has the six variants InvalidInput, Length, Overflow, Singular, RankDeficient, Write, and is `non_exhaustive`, `Copy`, `Eq`, with a `Display`. | src/error.rs:5-30 | R |
| D1.12 | The crate has no dependency except the shared `num_core` crate (AGENTS.md owner exception) and is `no_std`. | AGENTS.md section 1.3; PLAN.md:24 | C: `cargo tree -e normal --offline`; R: `grep -n no_std src/lib.rs` |
| D2.1 | `determinant(a, n)` equals the Leibniz sum on fresh random matrices, n = 0 to 7, entries in -50..50, not in tests/fixtures/. | spec/determinant.yaml `formula`, `validation` | O |
| D2.2 | `determinant` of the 0 by 0 matrix is 1. | spec/determinant.yaml `formula` | P: `determinant(&[], 0, &mut [])` is `Ok(1)` |
| D2.3 | `solve` gives out[i]/den equal to the `Fraction` solution of A x = b on fresh points, n = 1 to 7. | spec/solve.yaml `formula` | O |
| D2.4 | `solve` returns a denominator above 0 with gcd(den, all out) = 1. | spec/solve.yaml `formula` | P |
| D2.5 | `adjugate` equals the cofactor-transpose by Leibniz minors on fresh points, n = 1 to 7. | spec/adjugate.yaml `validation` | O |
| D2.6 | `characteristic_polynomial` equals the Leibniz sum of principal minors on fresh points, n = 0 to 7. Leading coefficient 1 and second coefficient minus trace. | spec/characteristic_polynomial.yaml `formula` | O; P |
| D2.7 | `rank` equals the pivot count of `Fraction` elimination on fresh rectangular points up to 7 by 7. | spec/rank.yaml `formula` | O |
| D2.8 | `rref` equals the `Fraction` reduced echelon form on fresh points; each pivot is 1, each pivot column is otherwise 0, and the return value is the rank. | spec/rref.yaml `formula` | O; P |
| D2.9 | `inverse` equals the `Fraction` Gauss-Jordan inverse on fresh points; `inverse_with_determinant` returns the same inverse and the determinant of D2.1. | spec/inverse.yaml `formula` | O |
| D2.10 | `matrix_power` equals repeated exact multiplication for powers 0 to 12, and the inverse power for negative powers. | spec/inverse.yaml `formula` | O |
| D2.11 | `trace`, `transpose`, `multiply`, `identity`, `is_symmetric` equal the textbook definitions on fresh points, including non-square shapes for `transpose` and `multiply`. | spec/inverse.yaml `functions` | O |
| D2.12 | `is_positive_definite_exact` agrees with the Sylvester leading-minor test (all leading principal minors above 0) on fresh symmetric points; a non-symmetric matrix gives false. | spec/inverse.yaml `formula` | O |
| D2.13 | `nullspace` returns one vector per free column with 1 at the free column and -R[i][f] at the pivot columns; `nullspace_integer` returns the same vectors scaled to integers. | spec/spaces.yaml `formula` | O |
| D2.14 | `column_space` returns the pivot columns of A; `row_space` returns the nonzero rows of the reduced form. | spec/spaces.yaml `formula` | O |
| D2.15 | `rank_nullity` returns (r, columns - r) with r equal to `rank`. | spec/spaces.yaml `summary` | P |
| D2.16 | `least_squares_exact` equals the `Fraction` solution of A'A x = A'b on fresh full-column-rank points. | spec/spaces.yaml `formula` | O |
| D2.17 | `solve_general` returns a particular solution and a null-space basis for a consistent system, and the Inconsistent variant of `GeneralSolution` (or its documented equal) otherwise. | spec/spaces.yaml `signatures` | O; R: `grep -n 'enum GeneralSolution' -A12 src/spaces.rs` |
| D2.18 | `residual_exact` equals the `Fraction` value of b - A x as documented, on fresh points. | spec/spaces.yaml `signatures` | O |
| D2.19 | `projection_matrix` equals A (A'A)^-1 A' exactly on fresh full-column-rank points. | spec/spaces.yaml `summary` | O |
| D2.20 | Every `Fraction` result is reduced with a denominator above 0. | PLAN.md:13; spec/rref.yaml `formula` | P over all functions returning `Fraction` |
| D3.1 | Each function that takes an array returns `Error::Length` when `a` has the wrong item count, for 0 and for one item too few and too many. | spec/*.yaml `range_note` | P |
| D3.2 | Each function that takes `work` or `out` returns `Error::Length` for a slice one item shorter than the stated minimum (n*n for determinant, adjugate; n*(n+1) work and n out for solve; 2*n*n work and n+1 out for characteristic_polynomial; rows*columns for rank, rref; 2*n*n `Fraction` for inverse; 5*n*n for matrix_power; rows*(columns+1) for solve_general). A slice of exactly the minimum works. | spec/*.yaml `range_note` | P |
| D3.3 | `Error::Length` names the argument, the expected count and the found count. | src/error.rs:12-16 | P |
| D3.4 | `Error::Overflow` is returned, with no panic, for entries i64::MAX and i64::MIN in determinant, solve, adjugate, characteristic_polynomial, rank, rref, inverse, matrix_power, multiply, trace and the spaces functions, wherever an exact value does not fit in i128. | spec/*.yaml `range_note` | P |
| D3.5 | `Error::Overflow` is returned when `rows * columns` does not fit in usize (rank, rref). | spec/rank.yaml, spec/rref.yaml `range_note` | P |
| D3.6 | `Error::Singular` is returned by `solve` and `inverse` for a matrix with determinant 0, including the zero matrix and a matrix with two equal rows. | spec/solve.yaml, spec/inverse.yaml `range_note` | P |
| D3.7 | `Error::InvalidInput` is returned for n = 0 in `inverse`, `matrix_power` and for an empty matrix in the spaces functions. `determinant` and `characteristic_polynomial` accept n = 0. | spec/inverse.yaml, spec/spaces.yaml `range_note` | P |
| D3.8 | `Error::RankDeficient` is returned by `least_squares_exact` and `projection_matrix` when the columns of A depend on each other. | spec/spaces.yaml `range_note` | P |
| D3.9 | `Error::Write` is reachable from a public call, or a doc finding names the variant as unreachable. | src/error.rs | P: search; R |
| D3.10 | Each of the six variants is reachable from a public call. | src/error.rs | P |
| D3.11 | A function that returns an error leaves `out` unchanged where that costs nothing, and its doc says whether it does. | PLAN.md:25-26 | P: fill `out` with a sentinel, force each error, compare |
| D3.12 | No function panics for any input in D3.1 to D3.8 and for rows or columns equal to 0 and to usize::MAX. | PLAN.md:27 | P: run under `catch_unwind` in a std test |
| D3.13 | A matrix with a dimension of zero has rank 0 and `rref` returns 0. | spec/rank.yaml `formula` | P |
| D3.14 | Entries 0, negative values, i64::MIN and i64::MAX give the exact answer or `Overflow`, never a wrong value (compare with O when Python gives a value that fits in i128). | PLAN.md:27 | O |
| D3.15 | The boundary of the i128 range: a determinant of exactly 2^127 - 1 is returned; one above gives `Overflow`. | spec/determinant.yaml `range_note` | O: built from a diagonal matrix |
| D3.16 | `matrix_power` with power 0 gives the identity, power 1 gives A, a negative power of a singular matrix gives `Singular`, and i64::MIN as power gives an error, not a panic. | spec/inverse.yaml `formula` | P |
| D3.17 | `multiply` with `dims` containing 0 gives an empty or zero result and a correct length check; mismatched `a` and `b` lengths give `Error::Length`. | spec/inverse.yaml `signatures` | P |
| D3.18 | The 1 by 1 matrix works in every square function. | PLAN.md | O |
| D4.1 | A times `adjugate(A)` equals det(A) times the identity, with the same d on the diagonal. | spec/adjugate.yaml `formula` | P, n = 1 to 7 |
| D4.2 | det(A B) = det(A) det(B); det(A') = det(A); det(k A) = k^n det(A); swapping two rows negates det. | field identity | P, n = 1 to 4 |
| D4.3 | Cayley-Hamilton: p(A) is the zero matrix for p = `characteristic_polynomial(A)`. | spec/characteristic_polynomial.yaml `validation` | P, n = 0 to 7 |
| D4.4 | The last coefficient of the characteristic polynomial is (-1)^n det(A); the second coefficient is minus the trace. | spec/characteristic_polynomial.yaml `formula` | P |
| D4.5 | A times each vector of `nullspace` is 0; `nullspace_integer` vectors are primitive (gcd 1) or the doc says otherwise. | spec/spaces.yaml `validation` | P |
| D4.6 | Rank-nullity: rank + nullity = columns. rank(A) = rank(A'). rank(A) <= min(rows, columns). | field identity | P |
| D4.7 | A x = b: `solve` output times A, divided by the denominator, gives b exactly. | spec/solve.yaml `validation` | P |
| D4.8 | Round trip: A times `inverse(A)` is the identity; `inverse(inverse(A))` is A; `inverse(A')` is `inverse(A)'`. | spec/inverse.yaml `validation` | P |
| D4.9 | `matrix_power(A, p + q)` equals `matrix_power(A, p)` times `matrix_power(A, q)`. | field identity | P |
| D4.10 | `rref` is idempotent: rref of the rref is the same matrix. The rank of rref equals the rank of A. | spec/rank.yaml `validation` | P |
| D4.11 | A' times the least-squares residual is 0, and the residual is the minimum: for any other x, the squared norm is not smaller. | spec/spaces.yaml `validation` | P |
| D4.12 | `projection_matrix` P is symmetric and idempotent (P P = P), and P A = A. | field identity | P |
| D4.13 | `transpose(transpose(A)) = A`; `multiply(A, identity) = A`; `trace(A B) = trace(B A)`. | field identity | P |
| D4.14 | `is_positive_definite_exact(A)` is true for A = B' B with B of full column rank, and false when any diagonal entry is 0 or less. | spec/inverse.yaml `formula` | P |
| D4.15 | The column space has `rank` vectors; each is a column of A. The row space has `rank` rows. | spec/spaces.yaml `formula` | P |
| D4.16 | `solve_general` particular solution x0 satisfies A x0 = b and A times each basis vector is 0. | spec/spaces.yaml `signatures` | P |
| D5.1 | The C library (capi/) exports `rm_linalgsmall_determinant`, `_solve`, `_adjugate`, `_rank`, `_rref`, `_characteristic_polynomial` (6 functions). | capi/include/ricemath_linalg_small.h:44-49 | C: `grep -n 'rm_linalgsmall_' capi/include/*.h` |
| D5.2 | The C library exports the 18 functions of inverse and spaces as `rm_python_*` (inverse, inverse_with_determinant, matrix_power, trace, transpose, multiply, identity, is_symmetric, is_positive_definite_exact, nullspace, nullspace_integer, column_space, row_space, rank_nullity, solve_general, least_squares_exact, residual_exact, projection_matrix). A finding names the prefix `rm_python_` and the one common signature as an API doc finding, not a failure. | capi/include/ricemath_linalg_small.h:50-67 | C: `grep -n 'rm_python_'` |
| D5.3 | Each C function returns an `int32_t` status; each of the six `Error` variants maps to a distinct status, and success is 0. | capi/include/ricemath_linalg_small.h; docs/c-api.md | C: C program that forces each error; R: header |
| D5.4 | The C library replays the fixtures for the 6 `rm_linalgsmall_*` functions exactly. | tests/fixtures/values.tsv | C: build and run the C replay in the gate |
| D5.5 | wasm (wasm/js/index.d.ts) exports 26 functions: determinant, solve, adjugate, characteristicPolynomial, rank, rref, inverse, inverseWithDeterminant, matrixPower, trace, transpose, multiply, identity, isSymmetric, isPositiveDefiniteExact, nullspace, nullspaceInteger, columnSpace, rowSpace, rankNullity, solveGeneral, leastSquaresExact, residualExact, projectionMatrix (24 named here, plus `init` and the `LinalgError` class). | wasm/js/index.d.ts:2-61 | C: `grep -c '^export function' wasm/js/index.d.ts` (expect 25 with `init`) |
| D5.6 | wasm `LinalgError` carries the variant name (InvalidInput, Length, Overflow, Singular, RankDeficient, Write) and the argument name. | wasm/js/index.d.ts:6-12 | R; C: Node script forcing each error |
| D5.7 | wasm functions return `bigint` and `Ratio {numerator, denominator}` as `bigint`, with no loss for values above 2^53. | wasm/js/index.d.ts:4 | C: Node script on a value above 2^53 |
| D5.8 | wasm replays the fixtures of values.tsv and spaces.tsv exactly. | tests/fixtures/ | C: Node replay |
| D5.9 | Go pure (go/) exports 26 functions: Determinant, Solve, Adjugate, CharacteristicPolynomial, Rank, Rref, Inverse, InverseWithDeterminant, MatrixPower, Trace, Transpose, Multiply, Identity, IsSymmetric, IsPositiveDefiniteExact, Nullspace, NullspaceInteger, ColumnSpace, RowSpace, RankNullity, SolveGeneral, LeastSquaresExact, ResidualExact, ProjectionMatrix (24 names, with the types `Ratio` and `GeneralSolution`). | go/*.go `^func [A-Z]` lines | C: `grep -hn '^func [A-Z]' go/*.go` |
| D5.10 | Go pure uses `math/big` for i128 results and has no dependency (no `require`, no `go.sum`). | AGENTS.md section 4.7; go/go.mod | C: `cat go/go.mod`; `ls go/go.sum` fails |
| D5.11 | Go pure maps each of the six variants to a distinct error value or type. | go/errors.go | R: `grep -n 'Err\|type' go/errors.go` |
| D5.12 | Go pure replays the fixtures exactly. | tests/fixtures/ | C: `cd go && go test ./...` (run by SVERIF-2 only if allowed) |
| D5.13 | Go cgo (go/cgo/) exports only 6 functions on the base: Determinant, Solve, Adjugate, Rank, Rref, CharacteristicPolynomial. The 18 others are not a finding if an open binding row adds them. | go/cgo/linalgsmallcgo.go `^func [A-Z]` | C: grep; R: task service for an open row |
| D5.14 | Go cgo agrees with Go pure on the 6 functions for fresh points, and maps the C status to the same error as Go pure. | go/cgo/ | C: run both on the same inputs |
| D5.15 | Python ctypes (python/pyrmathlinalgsmall/) exports 24 functions plus `LinalgError` and `LinalgOverflowError` in `__all__` (26 names). | python/pyrmathlinalgsmall/__init__.py:15-42 | C: `python3 -I -c 'import pyrmathlinalgsmall as p; print(len(p.__all__))'` |
| D5.16 | Python functions return `int` and `fractions.Fraction`, never float. | python/pyrmathlinalgsmall/__init__.py `def` lines | R; P |
| D5.17 | Python maps each error variant to `LinalgError` with a `kind` and `name`, and Overflow to `LinalgOverflowError`. | python/pyrmathlinalgsmall/_native.py:177-190 | C: force each error |
| D5.18 | Python `multiply` takes two lists of rows (a different signature from the C and Rust form): the doc says so. | python/pyrmathlinalgsmall/__init__.py:311 | R |
| D5.19 | Python replays the fixtures exactly. | tests/fixtures/ | C: `python3 -I` replay |
| D5.20 | For one fresh point per function, C, wasm, Go pure, Python and Rust give the same result for every function that the binding exposes. | D2 | O |
| D5.21 | A binding absent from the base (pyo3, SIMD) is not a finding. Any binding directory present on the base but not named in D5.1 to D5.19 (excel/, perl/, matlab/, csharp/, ada/, java/, r/ and others) is listed by SVERIF-2 with its function count. | task text D5 | C: `ls` |
| D6.1 | Every public function has a doc comment with its rule, its errors and a tested example that compiles. | AGENTS.md section 4.2 | C: `cargo test --doc --offline`; count examples per `pub fn` |
| D6.2 | Every public function doc states units (none: integers), the valid range (the `range_note`), and the citation. | spec/*.yaml `range_note`, `citations` | R |
| D6.3 | The citation of each function exists in docs/bibliography/functions.toml and in docs/methods/. | AGENTS.md section 1.5 | C: `python3 -I tools/bibliography.py --check` |
| D6.4 | Spec citations with `locator: "missing"` are listed in docs/missing-citations.txt, or are a finding. | spec/*.yaml `citations`; docs/missing-citations.txt | R |
| D6.5 | The f32 rule (owner decision D45) does not apply: no function has a float type. The doc of each function says "exact integer; no float" or an equal. Missing statement is a doc finding. | task text D6; spec/inverse.yaml `range_note` | R |
| D6.6 | The doc of each function that can fail names each error variant that it returns. | AGENTS.md section 4.2 | R |
| D6.7 | No `unsafe` and no allocation in src/; `capi/` uses `unsafe` only at the C boundary with a `// SAFETY:` comment. | AGENTS.md section 4.3 | C: `grep -rn 'unsafe' src/`; `grep -rn 'unsafe' capi/src` and count `SAFETY` |
| D6.8 | Spec range_note work-size claims equal the docs and the code checks (D3.2). | spec/*.yaml | R |
| D6.9 | The README and CHANGELOG list all 24 functions. | AGENTS.md section 3.1 | C: `grep -c` for each name |
| D7.1 | `tests/fixtures/values.tsv` and `spaces.tsv` were made by `tools/oracle/gen_fixtures.py` and `gen_spaces.py`, and the generator does not call the crate. | AGENTS.md section 2; tests/fixtures/MANIFEST | C: manifest hash check; `grep -n 'ricemath' tools/oracle/*.py` has no import of the crate |
| D7.2 | The oracle method differs from the crate method (Leibniz and `Fraction` against Bareiss and Faddeev-LeVerrier). | PLAN.md:31-32 | R |
| D7.3 | No test compares the crate with itself (for example a result against the same function with other arguments as the only oracle). | spec/*.yaml `validation` | R: SVERIF-2 reads test names only after the grade rule allows it |
| D7.4 | Comparisons are exact equality; no test uses a tolerance. | spec `validation` (exact) | C: `grep -rn 'abs_diff\|epsilon\|tol' tests/` has no hit |
| D7.5 | No test is `#[ignore]` without a `reason`. | task text D7 | C: `grep -rn '#\[ignore' tests src capi go python` |
| D7.6 | Fixture row counts equal the spec claims: determinant 82 (one overflow), solve 81 (9 singular), rank 101, rref 101, adjugate 68, characteristic_polynomial 68. | spec/*.yaml `validation` | C: `awk -F'\t' '{c[$1]++} END{for(k in c) print k, c[k]}' tests/fixtures/values.tsv` |
| D7.7 | Each spec `validation` entry names a test file that exists. | spec/*.yaml | C: `ls tests/determinant.rs tests/solve.rs tests/polynomial.rs tests/echelon.rs tests/spaces.rs` |
| D7.8 | Each function has an error-path test for every variant that its `range_note` names. | spec/*.yaml `range_note` | R |
| D7.9 | The fixture set holds rows for singular, overflow, 1 by 1, 0 by 0, rectangular and negative-entry cases. | D3 | C: count rows by `error` column |
| D7.10 | `tools/gate.sh` runs the doc tests, the lint, the fixture manifest check and every present binding step, and ends with `GATE GREEN`. | AGENTS.md section 4.4 | C: `bash tools/gate.sh \| tail -1` |
