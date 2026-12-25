# Inverse, null space and exact least squares (Rust)

Task: LINALGSMALL-INVERSE-NULLSPACE-AND-EXACT-LEAST-SQUARES-RS.

## Signatures

`Ratio` is `echelon::Ratio`. Matrices are row by row. The caller gives all work memory.

Module `inverse` (`src/inverse.rs`):

- `inverse(a: &[i64], n, work: &mut [Ratio], out: &mut [Ratio]) -> Result<(), Error>` (`work`: `2 n n`)
- `inverse_with_determinant(a, n, work, det_work: &mut [i128], out) -> Result<i128, Error>`
- `matrix_power(a, n, power: i64, work: &mut [Ratio], out: &mut [Ratio]) -> Result<(), Error>` (`work`: `5 n n`)
- `trace`, `transpose`, `multiply(a, b, (r, k, c), out: &mut [i128])`, `identity`, `is_symmetric`
- `is_positive_definite_exact(a, n, work: &mut [Ratio]) -> Result<bool, Error>`

Module `spaces` (`src/spaces.rs`):

- `nullspace(a, rows, columns, work, out: &mut [Ratio]) -> Result<usize, Error>` (nullity)
- `nullspace_integer(a, rows, columns, work, out: &mut [i128]) -> Result<usize, Error>`
- `column_space(a, rows, columns, work, out: &mut [i64]) -> Result<usize, Error>` (rank)
- `row_space(a, rows, columns, work, out: &mut [Ratio]) -> Result<usize, Error>` (rank)
- `rank_nullity(a, rows, columns, work: &mut [i128]) -> Result<(usize, usize), Error>`
- `solve_general(a, rows, columns, b, work, particular, out) -> Result<GeneralSolution, Error>`;
  `GeneralSolution` is `Inconsistent` or `Solution { nullity }`
- `least_squares_exact(a, rows, columns, b, gram: &mut [i64], work: &mut [i128], out: &mut [Ratio])`
- `residual_exact(a, rows, columns, b, x: &[Ratio], out) -> Result<Ratio, Error>` (squared norm; the residual goes to `out`)
- `projection_matrix(a, rows, columns, gram, work, out)`

New error: `Error::RankDeficient`. An empty matrix gives `Error::InvalidInput`.

## Measured accuracy

All results are exact. The tests compare with `tests/fixtures/spaces.tsv`, made by
`tools/oracle/gen_spaces.py` with Python `fractions.Fraction` and its own elimination code
(142 rows: 41 matrices from 1x1 to 8x8 and rectangular, with rank-deficient products of thin
matrices, 7 scaled Hilbert matrices of order 2 to 8, 11 least-squares cases, 24 definiteness
cases). The tests also check `A * inverse = I`, `A * v = 0` for each null vector, the count of
basis vectors (`columns - rank`) and `A' * residual = 0`.

The Hilbert matrix scaled by `lcm(1..2n-1)` has integer entries that fit in `i64`; its exact inverse
fits in `i128` up to order 8, the largest order tested.

## Left out, with the reason

- `adjugate`: it exists already in `solve::adjugate`; it is not built again.
- Floating-point forms (`_f32`) and uncertainty forms (`_u`, `_propagate`): the crate has none for any
  function, and the gain of this crate is the exact result.
- Rational input matrices: the input type is `i64`, as in the present functions.
- The folder `docs/sverif/` does not exist in this repository, so no draft spec was moved.

## Sources

All algorithms are textbook Gauss-Jordan elimination, derived for this task; no source was read
(`read: via` this task in `spec/inverse.yaml` and `spec/spaces.yaml`). The positive-definite test uses
Sylvester's criterion in its elimination form, also derived.

## wasm binding

All new public functions have a wasm operation (6 to 23), a function in `wasm/js/linalg.js` and a type in `wasm/js/index.d.ts`. Fractions come back as `{ numerator, denominator }`. `solveGeneral` gives `null` for an inconsistent system. A missing full column rank gives a `LinalgError` of kind `RankDeficient`. Python and the C API are left to the next tasks.

## Languages that have the functions now

- C (header `capi/include/ricemath_linalg_small.h`, symbols `rm_python_*`, double only) and Python (ctypes): all functions.
- wasm (JavaScript and TypeScript): all functions.
- C# (`csharp/src/Spaces.cs`, `Rational` and `Counted` results): all 18 functions.
- Go (`go/spaces.go`, `go/inverse.go`), Ada (`ada/src/ricemath_linalg_small-spaces.ads`), and the Excel add-in (`LINALGSMALL.*`, fractions as text such as "3/2"): all functions; see `docs/go.md`, `docs/ada.md`, `docs/excel.md`.
- Java, Perl, MATLAB and Octave, R, Fortran, COBOL, Excel XLL: not yet. A continuation task binds them, in this order.
