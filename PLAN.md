# PLAN: ricemath-linalg-small

Status: seeded. The seed holds the error type, `determinant::determinant`, the fixtures of every planned function and
the gate. The other functions come row by row. The crate is public with version 0.1.0.

Exact linear algebra for small integer matrices: determinant, adjugate, characteristic polynomial, rank, reduced row echelon form and the solution of a linear system over one common denominator. no_std, no allocation, no rounding.

## Functions

- `determinant`: determinant(a: &[i64], n, work: &mut [i128]) -> i128 (seed)
- `solve`: solve(a, n, b, work, out: &mut [i128]) -> i128 (out has the numerators, the result is the common denominator, above 0, with no common factor), adjugate(a, n, work, out)
- `echelon`: type Fraction (the shared `num_core::Fraction`: reduced, denominator above 0; `Ratio` is a deprecated alias), rank(a, rows, columns, work) -> usize, rref(a, rows, columns, out: &mut [Fraction]) -> usize
- `polynomial`: characteristic_polynomial(a, n, work, out: &mut [i128]) (coefficients of det(x I - A), highest power first)

Signatures are the short form: a function that can fail gives `Result<_, Error>`, `out` and `work` or
`scratch` are slices of the caller, and a float function is generic over the sealed trait `Float`.

## Limits of the scope

The Hermite and Smith normal forms and the integer kernel are public in `ricemath-expmath`; a float determinant and solve are in `ricemath-finite-math`. They are not built again here. Numbers that need more than 128 bits give an overflow error; there is no big integer type.

## Design

- `no_std` with no allocation: the caller gives each buffer. No `unsafe`. Dependency: none.
- An error names the argument and the rule. A function that returns an error leaves `out` unchanged where
  that costs nothing, and its doc comment says so.
- No function panics for any input. Integer results that do not fit give `Error::Overflow`.

## Fixtures

`tests/fixtures/values.tsv` has the columns function, args, error, value, scale. Arguments have a semicolon
between them, list items a comma, and lists of lists a vertical bar. The generator sums over all permutations (the definition of the determinant) and eliminates with Python `Fraction`. The seed uses another method: Bareiss.

## Rows

1. `LINALGSMALL-SOLVE-AND-ADJUGATE`: exact solution of a linear system and the adjugate matrix
2. `LINALGSMALL-RANK-AND-ECHELON`: exact rank and reduced row echelon form over the rationals
3. `LINALGSMALL-CHARACTERISTIC-POLYNOMIAL`: exact characteristic polynomial of an integer matrix
4. The C library in `capi/`, then the wasm package in `wasm/`, then the Python package in `python/`.
