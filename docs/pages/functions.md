# ricemath-linalg-small

**Languages:** [Rust](https://github.com/ricemath/ricemath-linalg-small/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-linalg-small/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-linalg-small/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-linalg-small/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-linalg-small/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-linalg-small/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-linalg-small/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-linalg-small/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-linalg-small/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-linalg-small/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-linalg-small/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-linalg-small/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-linalg-small/blob/main/vb/README.md)


## Language coverage

Each language folder must have each function of the C header. The exceptions are in one table:
[language coverage](../language-coverage.md). The check is `tools/check_language_functions.py`.
The folders `r/`, `perl/`, `java/`, `fortran/`, `matlab/` and `excel-xll/` do not have the 18 functions
from `inverse` to `projection_matrix` yet.

## Number types

Each function `name` takes `f64`. `name_f32` takes `f32` and rounds once. `name_u` takes measured numbers. `name_ratio` takes integers and exact ratios. A ratio result is exact when the function has an exact formula; otherwise it is the `f64` result rounded once into a fraction. An integer that `f64` cannot hold, such as `9_007_199_254_740_993_i64`, is an error. For example, `determinant(&[2], 1, &mut [0])` returns `2`, `determinant_f32(&[2.0], 1, &mut [0.0])` returns `2.0`, and `determinant_ratio(&[2_i64], 1, &mut [0])` returns the exact fraction `2/1`. `determinant_u` accepts measured entries. See the [number forms list](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/number-forms.tsv).

## Number types

This crate works on integer matrices. Its public functions do not take `f64`, so they have no `_f32`, `_u` or `_ratio` forms. The `ExactNumber` input trait is available for exact-number helpers used by functions that accept real values. When such a function has an exact formula, its `name_ratio` result is exact; otherwise it rounds the ratio input once to `f64`. An integer that `f64` cannot hold is an error. For example, `9_007_199_254_740_992_i64.to_f64()` gives `Some(9_007_199_254_740_992.0)`, while `9_007_199_254_740_993_i64.to_f64()` gives `None`. The [number forms list](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/number-forms.tsv) records each function's forms.

## In plain words

This library does exact arithmetic on small tables of whole numbers, called [matrices](https://en.wikipedia.org/wiki/Matrix_(mathematics)). It gives exact answers: it never rounds, it needs no <abbr title="memory that a program asks for while it runs">heap memory</abbr>, and it works in <abbr title="the library uses only the core of Rust, so it runs without an operating system">no_std</abbr> code.

**What you can do with it:**

- Find the [determinant](https://en.wikipedia.org/wiki/Determinant) of a square matrix: [determinant](#determinant).
- Solve a [system of linear equations](https://en.wikipedia.org/wiki/System_of_linear_equations) and get each answer as a fraction over one common denominator: [solve](#solve).
- Find the [adjugate](https://en.wikipedia.org/wiki/Adjugate_matrix) of a matrix, even when the matrix has no inverse: [adjugate](#adjugate).
- Count the [linearly independent](https://en.wikipedia.org/wiki/Linear_independence) rows of a matrix, that is its [rank](https://en.wikipedia.org/wiki/Rank_(linear_algebra)): [rank](#rank).
- Reduce a matrix to its [reduced row echelon form](https://en.wikipedia.org/wiki/Row_echelon_form) with exact fractions: [rref](#rref).
- Get the coefficients of the [characteristic polynomial](https://en.wikipedia.org/wiki/Characteristic_polynomial) of a square matrix: [characteristic_polynomial](#characteristic_polynomial).

**Who uses it:**

- Embedded engineers solve small control and calibration systems on a [microcontroller](https://en.wikipedia.org/wiki/Microcontroller) that has no heap memory and no [floating-point](https://en.wikipedia.org/wiki/Floating-point_arithmetic) unit.
- [Computer algebra](https://en.wikipedia.org/wiki/Computer_algebra) authors and number theorists need exact determinants and ranks, because a rounded answer can hide a zero.
- Students and teachers check hand calculations of determinants, adjugates and echelon forms.
- Control engineers compute the characteristic polynomial of a small system, because its roots tell if the system is [stable](https://en.wikipedia.org/wiki/Stability_theory).

**Main topics:**

- [Determinant](https://en.wikipedia.org/wiki/Determinant): one number that tells how a matrix scales area or volume, and if it has an inverse.
- [System of linear equations](https://en.wikipedia.org/wiki/System_of_linear_equations): several equations in several unknowns, written as `A x = b`.
- [Adjugate matrix](https://en.wikipedia.org/wiki/Adjugate_matrix): a matrix built from [cofactors](https://en.wikipedia.org/wiki/Minor_(linear_algebra)#Cofactor_expansion), with `A` times its adjugate equal to the determinant times the [identity matrix](https://en.wikipedia.org/wiki/Identity_matrix).
- [Rank](https://en.wikipedia.org/wiki/Rank_(linear_algebra)): how many rows of a matrix are independent of each other.
- [Row echelon form](https://en.wikipedia.org/wiki/Row_echelon_form): the staircase shape that row operations give.
- [Characteristic polynomial](https://en.wikipedia.org/wiki/Characteristic_polynomial): the [polynomial](https://en.wikipedia.org/wiki/Polynomial) whose roots are the [eigenvalues](https://en.wikipedia.org/wiki/Eigenvalues_and_eigenvectors) of a matrix.

**A small example.** The matrix with rows `3 8` and `4 6` has determinant −14, and the equations `3x + 8y = −14` and `4x + 6y = 3` have the answer `x = 108/14` and `y = −65/14`:

```rust
use ricemath_linalg_small::determinant::determinant;
use ricemath_linalg_small::solve::solve;
let mut work = [0; 6];
let mut out = [0; 2];
assert_eq!(determinant(&[3, 8, 4, 6], 2, &mut work), Ok(-14));
assert_eq!(solve(&[3, 8, 4, 6], 2, &[-14, 3], &mut work, &mut out), Ok(14));
assert_eq!(out, [108, -65]); // x = 108/14, y = -65/14
```

![The two rows 3,8 and 4,6 drawn as arrows. They span a parallelogram with area 14, so the determinant has size 14.](../images/determinant-area.svg)

The caller gives every buffer. Each entry of a matrix is an <abbr title="a signed whole number of 64 bits, from −9223372036854775808 to 9223372036854775807">i64</abbr>. Results and inner values are <abbr title="a signed whole number of 128 bits, about ±1.7 × 10^38">i128</abbr>. A value that does not fit in `i128` gives an [overflow](https://en.wikipedia.org/wiki/Integer_overflow) error. This library has no big integer type.

## Words to know

- [Matrix](https://en.wikipedia.org/wiki/Matrix_(mathematics)): a table of numbers in rows and columns. This library takes the entries row by row in one flat list.
- [Square matrix](https://en.wikipedia.org/wiki/Square_matrix): a matrix with as many rows as columns (`n` by `n`).
- [Determinant](https://en.wikipedia.org/wiki/Determinant): one number that you compute from a square matrix. It is 0 exactly when the matrix has no inverse.
- [Singular matrix](https://en.wikipedia.org/wiki/Invertible_matrix): a square matrix with determinant 0. It has no inverse.
- [Minor](https://en.wikipedia.org/wiki/Minor_(linear_algebra)): the determinant of a smaller square piece of a matrix.
- [Cofactor](https://en.wikipedia.org/wiki/Minor_(linear_algebra)#Cofactor_expansion): a minor with a plus or minus sign.
- [Adjugate](https://en.wikipedia.org/wiki/Adjugate_matrix): the [transpose](https://en.wikipedia.org/wiki/Transpose) of the matrix of cofactors.
- [Identity matrix](https://en.wikipedia.org/wiki/Identity_matrix): the square matrix with 1 on the diagonal and 0 elsewhere.
- [System of linear equations](https://en.wikipedia.org/wiki/System_of_linear_equations): equations such as `3x + 8y = −14`, in which each unknown appears only to the first power.
- [Rank](https://en.wikipedia.org/wiki/Rank_(linear_algebra)): the number of independent rows of a matrix.
- [Pivot](https://en.wikipedia.org/wiki/Pivot_element): the non-zero entry that elimination uses to clear the entries in its column.
- [Gaussian elimination](https://en.wikipedia.org/wiki/Gaussian_elimination): the method that adds multiples of one row to the other rows to clear a column.
- [Reduced row echelon form](https://en.wikipedia.org/wiki/Row_echelon_form#Reduced_row_echelon_form) (RREF): a form in which each pivot is 1 and is the only non-zero entry in its column.
- [Rational number](https://en.wikipedia.org/wiki/Rational_number): a fraction of two whole numbers, such as `1/2`.
- [Common denominator](https://en.wikipedia.org/wiki/Lowest_common_denominator): one bottom number that serves for every fraction in a list.
- [Greatest common divisor](https://en.wikipedia.org/wiki/Greatest_common_divisor): the largest whole number that divides all numbers of a list.
- [Characteristic polynomial](https://en.wikipedia.org/wiki/Characteristic_polynomial): `det(x I − A)`, a polynomial in `x`.
- [Eigenvalue](https://en.wikipedia.org/wiki/Eigenvalues_and_eigenvectors): a root of the characteristic polynomial.
- [Trace](https://en.wikipedia.org/wiki/Trace_(linear_algebra)): the sum of the diagonal entries of a square matrix.
- [Coefficient](https://en.wikipedia.org/wiki/Coefficient): the number that multiplies a power of `x` in a polynomial.
- [Integer overflow](https://en.wikipedia.org/wiki/Integer_overflow): a result that is too big for its number type.
- [Fraction-free elimination](https://en.wikipedia.org/wiki/Bareiss_algorithm): elimination that uses only whole numbers, because each division is exact.
- <abbr title="the library uses only the core of Rust, so it runs without an operating system">no_std</abbr>: the library needs no operating system and no heap memory.
- <abbr title="a slice of memory that the caller gives to the function for its inner work or its result">buffer</abbr> (`work`, `out`): memory that you pass in, because the library does not allocate.

## How the parts fit together

The functions come in three groups. All of them take a matrix of `i64` entries, row by row.

![A map of the six functions: square-matrix functions, the linear system function, and the functions for any shape.](../images/call-map.svg)

- **Square matrices** (`n` by `n`): [determinant](#determinant), [adjugate](#adjugate) and [characteristic_polynomial](#characteristic_polynomial). These three share one idea: the adjugate times the matrix is the determinant times the identity, and the determinant is the last coefficient of the characteristic polynomial (up to the sign `(−1)^n`).
- **Linear systems**: [solve](#solve) takes a square matrix and a right-hand side. It fails with `Singular` when [determinant](#determinant) would give 0.
- **Any shape** (`rows` by `columns`): [rank](#rank) counts the pivots. [rref](#rref) gives the full echelon form and returns the same rank.

The usual order of calls:

1. To test if a square system has one answer, call [determinant](#determinant). A value other than 0 means one answer.
2. To get that answer, call [solve](#solve). It gives the numerators and one common denominator.
3. For a matrix that is not square, or may have many answers, call [rank](#rank) first. Then call [rref](#rref) to see the structure.
4. To find eigenvalues later, call [characteristic_polynomial](#characteristic_polynomial) and find its roots with another tool.

Use [rank](#rank) instead of [rref](#rref) when you need only the number: it needs `work` of `i128` and no fractions.

## Errors

Every function returns `Result<_, Error>`. The kinds that these functions return:

- `Length`: a slice has the wrong length. The error names the slice (`a`, `b`, `work` or `out`), the length that is needed and the length that was given.
- `Overflow`: the shape does not fit in `usize`, or an exact value does not fit in `i128`. The error names the function.
- `Singular`: only [solve](#solve) returns it. The determinant of the matrix is 0.

## Determinant and characteristic polynomial

These two functions work on a square matrix. They are in the modules `determinant` and `polynomial`.

### determinant

**In plain words:** It gives the determinant of a square matrix of whole numbers. You need it to know if a matrix has an inverse and if a linear system has one answer.

**Sources:** gap: Bareiss 1968 was not read: read none, locator missing. Method: [docs/methods/determinant.md#determinant](../methods/determinant.md#determinant).

**Inputs:**
- `a`: the matrix, a list of `n * n` `i64` entries, row by row. Any `i64` value is allowed.
- `n`: the number of rows and columns, a `usize`. `n = 0` is allowed.
- `work`: a buffer of at least `n * n` `i128` items. Its content after the call has no meaning.

**Result:** The determinant, as an `i128`. The determinant of the 0 by 0 matrix is 1.

**It fails when:** `a` does not have `n * n` items, or `work` has fewer than `n * n` items (`Length`). A product of two minors does not fit in `i128` (`Overflow`).

**Method:** Fraction-free elimination of Bareiss.

**More detail:** The determinant is one number that says how the matrix scales area (for `n = 2`) or volume (for `n = 3`). The sign tells if the matrix flips orientation. A determinant of 0 means that the rows depend on each other, so the matrix has no inverse. The [Bareiss algorithm](https://en.wikipedia.org/wiki/Bareiss_algorithm) is a form of [Gaussian elimination](https://en.wikipedia.org/wiki/Gaussian_elimination) that never leaves the whole numbers. Every entry that it computes is a [minor](https://en.wikipedia.org/wiki/Minor_(linear_algebra)) of the input, and every division is exact, so nothing is rounded. When a pivot is 0, the function swaps in a lower row and flips the sign. For the matrix `3 8 / 4 6` the result is `3 · 6 − 8 · 4 = −14`.

**How it fits:** [solve](#solve) uses the same elimination and returns `Singular` exactly when this function would give 0. [adjugate](#adjugate) is built from determinants of smaller matrices. The determinant is the constant term of the polynomial from [characteristic_polynomial](#characteristic_polynomial), up to the sign `(−1)^n`.

### characteristic_polynomial

**In plain words:** It gives the characteristic polynomial of a square matrix of whole numbers. You need it to find the eigenvalues of a matrix.

**Sources:** gap: no source was read and no derivation is given. Method: [docs/methods/polynomial.md#characteristic_polynomial](../methods/polynomial.md#characteristic_polynomial).

**Inputs:**
- `a`: the matrix, a list of `n * n` `i64` entries, row by row. Any `i64` value is allowed.
- `n`: the number of rows and columns, a `usize`. `n = 0` is allowed.
- `work`: a buffer of at least `2 * n * n` `i128` items. Its content after the call has no meaning.
- `out`: a buffer of at least `n + 1` `i128` items. The call writes the first `n + 1`.

**Result:** Nothing, but `out[..=n]` holds the coefficients of `det(x I − A)`, highest power first. The first one is 1. For the 0 by 0 matrix the polynomial is 1.

**It fails when:** `a` does not have `n * n` items, `work` has fewer than `2 * n * n` items, or `out` has fewer than `n + 1` items (`Length`). A product, a sum or a coefficient does not fit in `i128` (`Overflow`). After an error the content of `out` has no meaning.

**Method:** The method of Faddeev and LeVerrier.

**More detail:** The characteristic polynomial is `det(x I − A)`. Its roots are the [eigenvalues](https://en.wikipedia.org/wiki/Eigenvalues_and_eigenvectors) of the matrix. The second coefficient is minus the [trace](https://en.wikipedia.org/wiki/Trace_(linear_algebra)) and the last coefficient is the determinant, up to the sign `(−1)^n`. The [Faddeev–LeVerrier algorithm](https://en.wikipedia.org/wiki/Faddeev%E2%80%93LeVerrier_algorithm) builds the coefficients one by one from the traces of repeated matrix products. It divides by `k` at step `k`, and each division is exact. For `3 8 / 4 6` the result is `[1, −9, −14]`, which stands for `x² − 9x − 14`: the trace is 9 and the determinant is −14.

**How it fits:** The last coefficient is the [determinant](#determinant) up to a sign, and the second coefficient is minus the trace. The eigenvalues are the roots of this polynomial; this library does not find roots.

## Solving systems

The module `solve` holds [solve](#solve) and [adjugate](#adjugate).

### solve

**In plain words:** It solves a system of linear equations `A x = b` exactly. You need it when the answers must be exact fractions, not rounded decimals.

**Sources:** gap: Bareiss 1968 was not read: read none, locator missing. Method: [docs/methods/solve.md#solve](../methods/solve.md#solve).

**Inputs:**
- `a`: the matrix of the left sides, a list of `n * n` `i64` entries, row by row.
- `n`: the number of equations and unknowns, a `usize`. `n = 0` is allowed.
- `b`: the right sides, a list of exactly `n` `i64` items.
- `work`: a buffer of at least `n * (n + 1)` `i128` items. Its content after the call has no meaning.
- `out`: a buffer of at least `n` `i128` items. The numerators of `x` go to `out[..n]`.

**Result:** The common denominator, an `i128` above 0. The numerators and the denominator have no common factor, so `x[i] = out[i] / denominator`. For `n = 0` the result is 1. When the function returns an error, `out` is unchanged.

**It fails when:** `a` does not have `n * n` items, `b` does not have `n` items, `work` has fewer than `n * (n + 1)` items or `out` has fewer than `n` items (`Length`). The determinant of `a` is 0 (`Singular`). An exact inner value does not fit in `i128` (`Overflow`).

**Method:** Fraction-free Gauss–Jordan elimination of the matrix with the right side added.

**More detail:** The function writes the system as one wide matrix `[A | b]` and clears each pivot column, row by row, with whole-number steps only. At the end the diagonal holds the determinant of `A` and the last column holds the numerators of the answer. This is the same answer as [Cramer's rule](https://en.wikipedia.org/wiki/Cramer%27s_rule), but with far less work. The function then divides the numerators and the denominator by their [greatest common divisor](https://en.wikipedia.org/wiki/Greatest_common_divisor) and makes the denominator positive. The example `3x + 8y = −14`, `4x + 6y = 3` returns the denominator 14 and the numerators `[108, −65]`. Equations whose matrix is singular have no single answer, so the function stops with `Singular`.

**How it fits:** The elimination is close to the one in [determinant](#determinant). When [solve](#solve) gives `Singular`, call [rank](#rank) to see how far the matrix is from full rank, or [rref](#rref) to see the form of all answers. The inverse of `A` is [adjugate](#adjugate) divided by the determinant.

### adjugate

**In plain words:** It gives the adjugate of a square matrix of whole numbers. You need it to write the inverse of a matrix as whole numbers over one determinant.

**Sources:** complete. Method: [docs/methods/solve.md#adjugate](../methods/solve.md#adjugate).

**Inputs:**
- `a`: the matrix, a list of `n * n` `i64` entries, row by row.
- `n`: the number of rows and columns, a `usize`. `n = 0` is allowed.
- `work`: a buffer of at least `n * n` `i128` items. Its content after the call has no meaning.
- `out`: a buffer of at least `n * n` `i128` items. The adjugate goes there, row by row.

**Result:** Nothing, but `out[..n * n]` holds the adjugate, so that `a` times the adjugate is the determinant times the identity. It exists for a singular matrix too. The adjugate of a 1 by 1 matrix is 1. The adjugate of the 0 by 0 matrix has no items. When the function returns an error, `out` has no meaning.

**It fails when:** `a` does not have `n * n` items, or `work` or `out` has fewer than `n * n` items (`Length`). An exact inner value does not fit in `i128` (`Overflow`).

**Method:** The transpose of the matrix of cofactors, each cofactor from a determinant of a smaller matrix.

**More detail:** The [adjugate](https://en.wikipedia.org/wiki/Adjugate_matrix) of `A` is the [transpose](https://en.wikipedia.org/wiki/Transpose) of the matrix of [cofactors](https://en.wikipedia.org/wiki/Minor_(linear_algebra)#Cofactor_expansion). Each cofactor is a [minor](https://en.wikipedia.org/wiki/Minor_(linear_algebra)) with a plus or minus sign, as a checkerboard. The identity `A · adj(A) = det(A) · I` holds for every square matrix. When the determinant is not 0, the [inverse matrix](https://en.wikipedia.org/wiki/Invertible_matrix) is `adj(A) / det(A)`. For a 2 by 2 matrix the adjugate swaps the two diagonal entries and changes the sign of the other two: `3 8 / 4 6` gives `6 −8 / −4 3`.

**How it fits:** Multiply the adjugate by the matrix and you get the determinant from [determinant](#determinant) on the diagonal. To solve one system, use [solve](#solve): it is cheaper than the adjugate. The adjugate is useful when you need the whole inverse.

## Rank and echelon form

The module `echelon` holds [rank](#rank), [rref](#rref) and the type `Fraction`. Both functions take a matrix with any number of `rows` and `columns`. Both are also exported at the crate root.

`Fraction` is the exact fraction type of the shared number crate (`num_core::Fraction`, from `ricemath-core`). It is two `i128` values, always reduced, with a positive denominator; zero is `0/1`. The fields are private: read them with `numer()` and `denom()`, and make a value with `Fraction::new(n, d)` (it gives `None` when `d` is 0 or a part does not fit) or `Fraction::from_int(n)`. A value of this library goes into the other exact libraries with no conversion. The old name `Ratio` stays as a deprecated alias. Fill an output buffer with `Fraction::ZERO`: [rref](#rref) ignores the initial values.

![The matrix 2,0,1 over 0,0,0 becomes 1,0,1/2 over 0,0,0 under rref. The one pivot gives rank 1.](../images/echelon-steps.svg)

### rank

**In plain words:** It counts the independent rows of a matrix of whole numbers. You need it to know how many of your equations really add information.

**Sources:** gap: Bareiss 1968 was not read: read none, locator missing. Method: [docs/methods/echelon.md#rank](../methods/echelon.md#rank).

**Inputs:**
- `a`: the matrix, a list of `rows * columns` `i64` entries, row by row.
- `rows`: the number of rows, a `usize`.
- `columns`: the number of columns, a `usize`.
- `work`: a buffer of at least `rows * columns` `i128` items. Its content after the call has no meaning. Extra items are unchanged.

**Result:** The rank over the rationals, a `usize`. A matrix with `rows` or `columns` equal to 0 has rank 0.

**It fails when:** `a` does not have `rows * columns` items, or `work` is too short (`Length`). The shape does not fit in `usize`, or an exact inner value does not fit in `i128` (`Overflow`).

**Method:** Integer fraction-free elimination.

**More detail:** The [rank](https://en.wikipedia.org/wiki/Rank_(linear_algebra)) is the number of rows that do not depend on the others. It is also the number of pivots in an echelon form. The function uses the same whole-number elimination as [determinant](#determinant), so it needs no fractions and no rounding. A rank equal to `n` for an `n` by `n` matrix means that the determinant is not 0. Example: the 2 by 3 matrix `0 2 4 / 0 3 6` has rank 1, because the second row is a multiple of the first.

**How it fits:** [rref](#rref) returns the same number and also the echelon form. For a square matrix, a rank below `n` is the same fact as a zero [determinant](#determinant). If [solve](#solve) returns `Singular`, the rank shows how many equations are independent.

### rref

**In plain words:** It reduces a matrix of whole numbers to its reduced row echelon form, with exact fractions. You need it to see which unknowns are free and what each other unknown depends on.

**Sources:** complete. Method: [docs/methods/echelon.md#rref](../methods/echelon.md#rref).

**Inputs:**
- `a`: the matrix, a list of `rows * columns` `i64` entries, row by row.
- `rows`: the number of rows, a `usize`.
- `columns`: the number of columns, a `usize`.
- `out`: a buffer of at least `rows * columns` `Fraction` items. The initial values are ignored. Extra items are unchanged.

**Result:** The rank, a `usize`. The echelon form is in `out[..rows * columns]`, row by row. Each fraction is reduced and has a positive denominator. A matrix with `rows` or `columns` equal to 0 has rank 0. On a length or shape error `out` is unchanged. On an arithmetic overflow its matrix entries have no meaning.

**It fails when:** `a` does not have `rows * columns` items, or `out` is too short (`Length`). The shape does not fit in `usize`, or an exact inner value does not fit in `i128` (`Overflow`).

**Method:** Gauss–Jordan elimination with exact reduced fractions.

**More detail:** The [reduced row echelon form](https://en.wikipedia.org/wiki/Row_echelon_form#Reduced_row_echelon_form) is a staircase. Each pivot is 1, and it is the only non-zero entry in its column. The pivots move to the right as you go down. The function uses [Gauss–Jordan elimination](https://en.wikipedia.org/wiki/Gaussian_elimination#Computing_the_reduced_row_echelon_form) on [rational numbers](https://en.wikipedia.org/wiki/Rational_number). It reduces each fraction as it goes, so every entry stays in lowest terms. Example: the matrix `2 0 1 / 0 0 0` gives rank 1, and the entry in row 1, column 3 is `1/2`.

**How it fits:** [rank](#rank) gives only the count, with plain integers. [solve](#solve) gives the answer of a square system with one answer. Use `rref` when the system is not square or has no single answer.

## Inverse, spaces and exact least squares

The modules `inverse` and `spaces` hold the functions below. All results are exact: they are whole numbers or `Fraction` fractions. There are no floating-point forms and no uncertainty forms, because the gain of this crate is the exact result. The caller gives the work memory. `adjugate` is in [adjugate](#adjugate) already. Units: matrix entries have no unit; matrices are stored row by row.

### inverse

**In plain words:** The exact inverse of a square matrix, as fractions.

**Sources:** complete. Method: [docs/methods/inverse.md#inverse](../methods/inverse.md#inverse).

**Call:** `inverse(a, n, work, out)`

**Inputs:** `a`: `n * n` `i64` entries. `n`: size, above 0. `work`: at least `2 * n * n` `Fraction` items. `out`: at least `n * n` `Fraction` items.

**It fails when:** `Length`; `InvalidInput` for `n = 0`; `Singular`; `Overflow`.

**Example:**

```rust
use ricemath_linalg_small::{Fraction, inverse::inverse};
let z = Fraction::ZERO;
let (mut work, mut out) = ([z; 8], [z; 4]);
inverse(&[2, 1, 5, 3], 2, &mut work, &mut out).unwrap();
// out is 3, -1, -5, 2
```

### inverse_with_determinant

**In plain words:** The inverse and the determinant.

**Sources:** complete. Method: [docs/methods/inverse.md#inverse_with_determinant](../methods/inverse.md#inverse_with_determinant).

**Call:** `inverse_with_determinant(a, n, work, det_work, out)`

**Inputs:** As `inverse`, plus `det_work`: at least `n * n` `i128` items.

**It fails when:** As `inverse`.

**Example:**

```rust
use ricemath_linalg_small::{Fraction, inverse::inverse_with_determinant};
let z = Fraction::ZERO;
let (mut work, mut out, mut dw) = ([z; 8], [z; 4], [0_i128; 4]);
assert_eq!(inverse_with_determinant(&[2, 1, 5, 3], 2, &mut work, &mut dw, &mut out), Ok(1));
```

### matrix_power

**In plain words:** A square matrix to an integer power; a negative power uses the inverse.

**Sources:** complete. Method: [docs/methods/inverse.md#matrix_power](../methods/inverse.md#matrix_power).

**Call:** `matrix_power(a, n, power, work, out)`

**Inputs:** `power`: an `i64`. `work`: at least `5 * n * n` `Fraction` items. `out`: at least `n * n` `Fraction` items.

**It fails when:** `Length`; `InvalidInput`; `Singular` (negative power); `Overflow`.

**Example:**

```rust
use ricemath_linalg_small::{Fraction, inverse::matrix_power};
let z = Fraction::ZERO;
let (mut work, mut out) = ([z; 20], [z; 4]);
matrix_power(&[1, 1, 1, 0], 2, 10, &mut work, &mut out).unwrap();
// out is 89, 55, 55, 34
```

### trace

**In plain words:** The sum of the diagonal.

**Sources:** complete. Method: [docs/methods/inverse.md#trace](../methods/inverse.md#trace).

**Call:** `trace(a, n)`

**Inputs:** `a`: `n * n` entries.

**It fails when:** `Length`; `Overflow`.

**Example:**

```rust
assert_eq!(ricemath_linalg_small::inverse::trace(&[1, 2, 3, 4], 2), Ok(5));
```

### transpose

**In plain words:** The transpose.

**Sources:** complete. Method: [docs/methods/inverse.md#transpose](../methods/inverse.md#transpose).

**Call:** `transpose(a, rows, columns, out)`

**Inputs:** `out`: at least `rows * columns` `i64` items.

**It fails when:** `Length`.

**Example:**

```rust
let mut out = [0; 6];
ricemath_linalg_small::inverse::transpose(&[1, 2, 3, 4, 5, 6], 2, 3, &mut out).unwrap();
assert_eq!(out, [1, 4, 2, 5, 3, 6]);
```

### multiply

**In plain words:** The product of an `r` by `k` and a `k` by `c` matrix, in `i128`.

**Sources:** complete. Method: [docs/methods/inverse.md#multiply](../methods/inverse.md#multiply).

**Call:** `multiply(a, b, (r, k, c), out)`

**Inputs:** `out`: at least `r * c` `i128` items.

**It fails when:** `Length`; `Overflow`.

**Example:**

```rust
let mut out = [0_i128; 4];
ricemath_linalg_small::inverse::multiply(&[1, 2, 3, 4], &[5, 6, 7, 8], (2, 2, 2), &mut out).unwrap();
assert_eq!(out, [19, 22, 43, 50]);
```

### identity

**In plain words:** The identity matrix.

**Sources:** complete. Method: [docs/methods/inverse.md#identity](../methods/inverse.md#identity).

**Call:** `identity(n, out)`

**Inputs:** `out`: at least `n * n` `i64` items.

**It fails when:** `Length`.

**Example:**

```rust
let mut out = [9; 4];
ricemath_linalg_small::inverse::identity(2, &mut out).unwrap();
assert_eq!(out, [1, 0, 0, 1]);
```

### is_symmetric

**In plain words:** Whether a square matrix equals its transpose.

**Sources:** complete. Method: [docs/methods/inverse.md#is_symmetric](../methods/inverse.md#is_symmetric).

**Call:** `is_symmetric(a, n)`

**Inputs:** `a`: `n * n` entries.

**It fails when:** `Length`.

**Example:**

```rust
assert_eq!(ricemath_linalg_small::inverse::is_symmetric(&[1, 2, 2, 1], 2), Ok(true));
```

### is_positive_definite_exact

**In plain words:** Whether a matrix is symmetric positive definite, with no tolerance.

**Sources:** gap: no source was read and no derivation is given. Method: [docs/methods/inverse.md#is_positive_definite_exact](../methods/inverse.md#is_positive_definite_exact).

**Call:** `is_positive_definite_exact(a, n, work)`

**Inputs:** `work`: at least `n * n` `Fraction` items.

**It fails when:** `Length`; `InvalidInput` for `n = 0`; `Overflow`.

**Example:**

```rust
use ricemath_linalg_small::{Fraction, inverse::is_positive_definite_exact};
let mut work = [Fraction::ZERO; 4];
assert_eq!(is_positive_definite_exact(&[2, -1, -1, 2], 2, &mut work), Ok(true));
assert_eq!(is_positive_definite_exact(&[1, 2, 2, 1], 2, &mut work), Ok(false));
```

### nullspace

**In plain words:** A basis of the null space, as fractions. Gives the nullity.

**Sources:** complete. Method: [docs/methods/spaces.md#nullspace](../methods/spaces.md#nullspace).

**Call:** `nullspace(a, rows, columns, work, out)`

**Inputs:** `work`: at least `rows * columns` `Fraction` items. `out`: at least `nullity * columns` `Fraction` items, one vector after another.

**It fails when:** `Length`; `InvalidInput` for an empty matrix; `Overflow`.

**Example:**

```rust
use ricemath_linalg_small::{Fraction, spaces::nullspace};
let z = Fraction::ZERO;
let (mut work, mut out) = ([z; 6], [z; 6]);
assert_eq!(nullspace(&[1, 2, 3, 2, 4, 6], 2, 3, &mut work, &mut out), Ok(2));
// vectors (-2, 1, 0) and (-3, 0, 1)
```

### nullspace_integer

**In plain words:** The null space basis with whole numbers.

**Sources:** complete. Method: [docs/methods/spaces.md#nullspace_integer](../methods/spaces.md#nullspace_integer).

**Call:** `nullspace_integer(a, rows, columns, work, out)`

**Inputs:** `out`: at least `nullity * columns` `i128` items.

**It fails when:** As `nullspace`.

**Example:**

```rust
use ricemath_linalg_small::{Fraction, spaces::nullspace_integer};
let z = Fraction::ZERO;
let (mut work, mut out) = ([z; 4], [0_i128; 4]);
assert_eq!(nullspace_integer(&[3, 2], 1, 2, &mut work, &mut out), Ok(1));
assert_eq!(out[..2], [-2, 3]);
```

### column_space

**In plain words:** A basis of the column space: the pivot columns of `a`. Gives the rank.

**Sources:** complete. Method: [docs/methods/spaces.md#column_space](../methods/spaces.md#column_space).

**Call:** `column_space(a, rows, columns, work, out)`

**Inputs:** `out`: at least `rank * rows` `i64` items.

**It fails when:** As `nullspace`.

**Example:**

```rust
use ricemath_linalg_small::{Fraction, spaces::column_space};
let z = Fraction::ZERO;
let (mut work, mut out) = ([z; 6], [0; 6]);
assert_eq!(column_space(&[1, 2, 3, 2, 4, 6], 2, 3, &mut work, &mut out), Ok(1));
assert_eq!(out[..2], [1, 2]);
```

### row_space

**In plain words:** A basis of the row space: the non-zero rows of the reduced form. Gives the rank.

**Sources:** complete. Method: [docs/methods/spaces.md#row_space](../methods/spaces.md#row_space).

**Call:** `row_space(a, rows, columns, work, out)`

**Inputs:** `out`: at least `rank * columns` `Fraction` items.

**It fails when:** As `nullspace`.

**Example:**

```rust
use ricemath_linalg_small::{Fraction, spaces::row_space};
let z = Fraction::ZERO;
let (mut work, mut out) = ([z; 6], [z; 6]);
assert_eq!(row_space(&[2, 4, 6, 1, 2, 3], 2, 3, &mut work, &mut out), Ok(1));
```

### rank_nullity

**In plain words:** The rank and the nullity.

**Sources:** complete. Method: [docs/methods/spaces.md#rank_nullity](../methods/spaces.md#rank_nullity).

**Call:** `rank_nullity(a, rows, columns, work)`

**Inputs:** `work`: at least `rows * columns` `i128` items.

**It fails when:** As `rank`.

**Example:**

```rust
use ricemath_linalg_small::spaces::rank_nullity;
assert_eq!(rank_nullity(&[1, 2, 3, 2, 4, 6], 2, 3, &mut [0; 6]), Ok((1, 2)));
```

### solve_general

**In plain words:** The general solution of `A x = b`: a particular solution (free unknowns 0) and a null space basis, or `Inconsistent`.

**Sources:** complete. Method: [docs/methods/spaces.md#solve_general](../methods/spaces.md#solve_general).

**Call:** `solve_general(a, rows, columns, b, work, particular, out)`

**Inputs:** `work`: at least `rows * (columns + 1)` `Fraction` items. `particular`: `columns` items. `out`: `nullity * columns` items.

**It fails when:** `Length`; `InvalidInput` for an empty matrix; `Overflow`.

**Example:**

```rust
use ricemath_linalg_small::{Fraction, spaces::{GeneralSolution, solve_general}};
let z = Fraction::ZERO;
let (mut work, mut p, mut basis) = ([z; 8], [z; 3], [z; 6]);
let got = solve_general(&[1, 2, 3, 2, 4, 6], 2, 3, &[6, 12], &mut work, &mut p, &mut basis);
assert_eq!(got, Ok(GeneralSolution::Solution { nullity: 2 }));
```

### least_squares_exact

**In plain words:** The exact least-squares solution from the normal equations `A'A x = A'b`.

**Sources:** complete. Method: [docs/methods/spaces.md#least_squares_exact](../methods/spaces.md#least_squares_exact).

**Call:** `least_squares_exact(a, rows, columns, b, gram, work, out)`

**Inputs:** `gram`: at least `columns * columns + columns` `i64` items. `work`: at least `columns * (columns + 2)` `i128` items. `out`: `columns` `Fraction` items.

**It fails when:** `Length`; `InvalidInput`; `RankDeficient`; `Overflow`.

**Example:**

```rust
use ricemath_linalg_small::{Fraction, spaces::least_squares_exact};
let z = Fraction::ZERO;
let (mut gram, mut work, mut out) = ([0; 6], [0; 8], [z; 2]);
least_squares_exact(&[1, 0, 1, 1, 1, 2], 3, 2, &[1, 2, 4], &mut gram, &mut work, &mut out).unwrap();
// x = (5/6, 3/2)
```

### residual_exact

**In plain words:** The residual `b - A x` and its squared norm.

**Sources:** complete. Method: [docs/methods/spaces.md#residual_exact](../methods/spaces.md#residual_exact).

**Call:** `residual_exact(a, rows, columns, b, x, out)`

**Inputs:** `out`: at least `rows` `Fraction` items.

**It fails when:** `Length`; `Overflow`.

**Example:**

```rust
use ricemath_linalg_small::{Fraction, spaces::residual_exact};
let z = Fraction::ZERO;
let x = [Fraction::new(5, 6).unwrap(), Fraction::new(3, 2).unwrap()];
let mut out = [z; 3];
assert_eq!(residual_exact(&[1, 0, 1, 1, 1, 2], 3, 2, &[1, 2, 4], &x, &mut out), Ok(Fraction::new(1, 6).unwrap()));
```

### projection_matrix

**In plain words:** The projection matrix `A (A'A)^-1 A'`.

**Sources:** complete. Method: [docs/methods/spaces.md#projection_matrix](../methods/spaces.md#projection_matrix).

**Call:** `projection_matrix(a, rows, columns, gram, work, out)`

**Inputs:** `gram`: `columns * columns` `i64` items. `work`: at least `3 * columns * columns + rows * columns` `Fraction` items. `out`: `rows * rows` items.

**It fails when:** `Length`; `InvalidInput`; `RankDeficient`; `Overflow`.

**Example:**

```rust
use ricemath_linalg_small::{Fraction, spaces::projection_matrix};
let z = Fraction::ZERO;
let (mut gram, mut work, mut out) = ([0; 1], [z; 5], [z; 4]);
projection_matrix(&[1, 1], 2, 1, &mut gram, &mut work, &mut out).unwrap();
// every entry is 1/2
```

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
