# ricemath-linalg-small

Languages: [Rust](functions.md) | [C](../c-api.md) | [JavaScript and TypeScript](../../wasm/js/README.md) | [Python](../../python/README.md) | [R](../../r/README.md) | [Java](../../java/README.md) | [C# and .NET](../../csharp/README.md) | [COBOL](../../cobol/README.md)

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

The module `echelon` holds [rank](#rank), [rref](#rref) and the type `Ratio`. Both functions take a matrix with any number of `rows` and `columns`. Both are also exported at the crate root.

`Ratio` is a rational entry of a reduced row echelon form. It has two public fields, `numerator` (an `i128` with the sign of the value) and `denominator` (an `i128`, above 0 in a returned value). A returned `Ratio` is reduced, and zero is `0/1`. You can fill an output buffer with any `Ratio` values, because [rref](#rref) ignores them.

![The matrix 2,0,1 over 0,0,0 becomes 1,0,1/2 over 0,0,0 under rref. The one pivot gives rank 1.](../images/echelon-steps.svg)

### rank

**In plain words:** It counts the independent rows of a matrix of whole numbers. You need it to know how many of your equations really add information.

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

**Inputs:**
- `a`: the matrix, a list of `rows * columns` `i64` entries, row by row.
- `rows`: the number of rows, a `usize`.
- `columns`: the number of columns, a `usize`.
- `out`: a buffer of at least `rows * columns` `Ratio` items. The initial values are ignored. Extra items are unchanged.

**Result:** The rank, a `usize`. The echelon form is in `out[..rows * columns]`, row by row. Each fraction is reduced and has a positive denominator. A matrix with `rows` or `columns` equal to 0 has rank 0. On a length or shape error `out` is unchanged. On an arithmetic overflow its matrix entries have no meaning.

**It fails when:** `a` does not have `rows * columns` items, or `out` is too short (`Length`). The shape does not fit in `usize`, or an exact inner value does not fit in `i128` (`Overflow`).

**Method:** Gauss–Jordan elimination with exact reduced fractions.

**More detail:** The [reduced row echelon form](https://en.wikipedia.org/wiki/Row_echelon_form#Reduced_row_echelon_form) is a staircase. Each pivot is 1, and it is the only non-zero entry in its column. The pivots move to the right as you go down. The function uses [Gauss–Jordan elimination](https://en.wikipedia.org/wiki/Gaussian_elimination#Computing_the_reduced_row_echelon_form) on [rational numbers](https://en.wikipedia.org/wiki/Rational_number). It reduces each fraction as it goes, so every entry stays in lowest terms. Example: the matrix `2 0 1 / 0 0 0` gives rank 1, and the entry in row 1, column 3 is `1/2`.

**How it fits:** [rank](#rank) gives only the count, with plain integers. [solve](#solve) gives the answer of a square system with one answer. Use `rref` when the system is not square or has no single answer.

<!-- user-page -->
