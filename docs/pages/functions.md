# ricemath-linalg-small

**Languages:** [Blood](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-linalg-small/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-linalg-small/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-linalg-small/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-linalg-small/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-linalg-small/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-linalg-small/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-linalg-small/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-linalg-small/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-linalg-small/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-linalg-small/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-linalg-small/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-linalg-small/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-linalg-small/blob/main/vb/README.md)


## Language coverage

Each language folder must have each function of the C header. The exceptions are in one table:
[language coverage](../language-coverage.md). The check is `tools/check_language_functions.py`.
The folders `r/`, `perl/`, `java/`, `fortran/`, `matlab/` and `excel-xll/` do not have the 18 functions
from `inverse` to `projection_matrix` yet.

## Number types

The current public functions take integer matrices. They do not have `_f32`, `_u` or `_ratio` forms. The exact number input trait is used by those forms when real-number functions are added. A ratio result is exact when its function has an  <<cut 370 chars by kit>>

## In plain words

This library does exact arithmetic on small tables of whole numbers, called [matrices](https://en.wikipedia.org/wiki/Matrix_(mathematics)). It gives exact answers: it never rounds, it needs no <abbr title="memory that a program asks for whi <<cut 160 chars by kit>>

**What you can do with it:**

- Find the [determinant](https://en.wikipedia.org/wiki/Determinant) of a square matrix: [determinant](#determinant).
- Solve a [system of linear equations](https://en.wikipedia.org/wiki/System_of_linear_equations) and get each answer as a fraction over one common denominator: [solve](#solve).
- Find the [adjugate](https://en.wikipedia.org/wiki/Adjugate_matrix) of a matrix, even when the matrix has no inverse: [adjugate](#adjugate).
- Count the [linearly independent](https://en.wikipedia.org/wiki/Linear_independence) rows of a matrix, that is its [rank](https://en.wikipedia.org/wiki/Rank_(linear_algebra)): [rank](#rank).
- Reduce a matrix to its [reduced row echelon form](https://en.wikipedia.org/wiki/Row_echelon_form) with exact fractions: [rref](#rref).
- Get the coefficients of the [characteristic polynomial](https://en.wikipedia.org/wiki/Characteristic_polynomial) of a square matrix: [characteristic_polynomial](#characteristic_polynomial).

**Who uses it:**

- Embedded engineers solve small control and calibration systems on a [microcontroller](https://en.wikipedia.org/wiki/Microcontroller) that has no heap memory and no [floating-point](https://en.wikipedia.org/wiki/Floating-point_arithmetic)  <<cut 5 chars by kit>>
- [Computer algebra](https://en.wikipedia.org/wiki/Computer_algebra) authors and number theorists need exact determinants and ranks, because a rounded answer can hide a zero.
- Students and teachers check hand calculations of determinants, adjugates and echelon forms.
- Control engineers compute the characteristic polynomial of a small system, because its roots tell if the system is [stable](https://en.wikipedia.org/wiki/Stability_theory).

**Main topics:**

- [Determinant](https://en.wikipedia.org/wiki/Determinant): one number that tells how a matrix scales area or volume, and if it has an inverse.
- [System of linear equations](https://en.wikipedia.org/wiki/System_of_linear_equations): several equations in several unknowns, written as `A x = b`.
- [Adjugate matrix](https://en.wikipedia.org/wiki/Adjugate_matrix): a matrix built from [cofactors](https://en.wikipedia.org/wiki/Minor_(linear_algebra)#Cofactor_expansion), with `A` times its adjugate equal to the determinant times the [id <<cut 62 chars by kit>>
- [Rank](https://en.wikipedia.org/wiki/Rank_(linear_algebra)): how many rows of a matrix are independent of each other.
- [Row echelon form](https://en.wikipedia.org/wiki/Row_echelon_form): the staircase shape that row operations give.
- [Characteristic polynomial](https://en.wikipedia.org/wiki/Characteristic_polynomial): the [polynomial](https://en.wikipedia.org/wiki/Polynomial) whose roots are the [eigenvalues](https://en.wikipedia.org/wiki/Eigenvalues_and_eigenvectors) <<cut 13 chars by kit>>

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

The caller gives every buffer. Each entry of a matrix is an <abbr title="a signed whole number of 64 bits, from −9223372036854775808 to 9223372036854775807">i64</abbr>. Results and inner values are <abbr title="a signed whole number of 128  <<cut 187 chars by kit>>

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

- **Square matrices** (`n` by `n`): [determinant](#determinant), [adjugate](#adjugate) and [characteristic_polynomial](#characteristic_polynomial). These three share one idea: the adjugate times the matrix is the determinant times the ident <<cut 108 chars by kit>>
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

**More detail:** The determinant is one number that says how the matrix scales area (for `n = 2`) or volume (for `n = 3`). The sign tells if the matrix flips orientation. A determinant of 0 means that the rows depend on each other, so the m <<cut 518 chars by kit>>

**How it fits:** [solve](#solve) uses the same elimination and returns `Singular` exactly when this function would give 0. [adjugate](#adjugate) is built from determinants of smaller matrices. The determinant is the constant term of the pol <<cut 94 chars by kit>>

### characteristic_polynomial

**In plain words:** It gives the characteristic polynomial of a square matrix of whole numbers. You need it to find the eigenvalues of a matrix.

**Sources:** gap: no source was read and no derivation is given. Method: [docs/methods/pol
KIT NOTE, NOT FILE CONTENT: this output was shortened by the kit; the file on disk is whole; show a part with sed -n A,Bp FILE (kit removed 26717 bytes)

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
