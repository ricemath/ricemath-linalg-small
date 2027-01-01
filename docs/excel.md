# Excel add-in

**Languages:** [Blood](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-linalg-small/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-linalg-small/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-linalg-small/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-linalg-small/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-linalg-small/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-linalg-small/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-linalg-small/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-linalg-small/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-linalg-small/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-linalg-small/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-linalg-small/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-linalg-small/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-linalg-small/blob/main/vb/README.md)

The add-in gives six Excel functions for small integer matrices. All results are exact.
The namespace is `LINALGSMALL`. The functions use the double-precision numbers of Excel.
A whole number that is larger than 2^53 comes back as digit text.

## Install

To install the add-in, follow the steps in "Build and sideload".

## Quick start

Type this formula in a cell:

```text
=LINALGSMALL.DETERMINANT({2,1;5,3}, 2)
```

The cell shows `1`. A bad argument shows an Excel error, such as `#NUM!`.

## Functions

| Excel name                 | Rust function                |
| -------------------------- | ---------------------------- |
| `LINALGSMALL.ADJUGATE`     | `adjugate`                   |
| `LINALGSMALL.DETERMINANT`  | `determinant`                |
| `LINALGSMALL.ECHELON`      | `rref`                       |
| `LINALGSMALL.POLYNOMIAL`   | `characteristic_polynomial`  |
| `LINALGSMALL.RANK`         | `rank`                       |
| `LINALGSMALL.SOLVE`        | `solve`                      |
| `LINALGSMALL.INVERSE`      | `inverse`                    |
| `LINALGSMALL.INVERSEDET`   | `inverse_with_determinant`   |
| `LINALGSMALL.MATRIXPOWER`  | `matrix_power`               |
| `LINALGSMALL.TRACE`        | `trace`                      |
| `LINALGSMALL.TRANSPOSE`    | `transpose`                  |
| `LINALGSMALL.MULTIPLY`     | `multiply`                   |
| `LINALGSMALL.IDENTITY`     | `identity`                   |
| `LINALGSMALL.ISSYMMETRIC`  | `is_symmetric`               |
| `LINALGSMALL.ISPOSDEF`     | `is_positive_definite_exact` |
| `LINALGSMALL.NULLSPACE`    | `nullspace`                  |
| `LINALGSMALL.NULLSPACEINT` | `nullspace_integer`          |
| `LINALGSMALL.COLUMNSPACE`  | `column_space`               |
| `LINALGSMALL.ROWSPACE`     | `row_space`                  |
| `LINALGSMALL.RANKNULLITY`  | `rank_nullity`               |
| `LINALGSMALL.SOLVEGENERAL` | `solve_general`              |
| `LINALGSMALL.LEASTSQUARES` | `least_squares_exact`        |
| `LINALGSMALL.RESIDUAL`     | `residual_exact`             |
| `LINALGSMALL.PROJECTION`   | `projection_matrix`          |

Each matrix argument is a range of whole numbers that fit in 64 bits.
Each size argument is a whole number from 0 to 4294967295.

### `ADJUGATE`

**In plain words:** The adjugate matrix of a square matrix.
**Call:** `=LINALGSMALL.ADJUGATE(a, n)`
**Inputs:** `a`: matrix, n rows and n columns. `n`: number of rows and columns.
**Result:** A matrix of n rows and n columns.
**Errors:** `#NUM!` when `n` is not a valid size. `#VALUE!` when `a` has the wrong number of entries.
**Example:** `=LINALGSMALL.ADJUGATE({2,1;5,3}, 2)` gives `3 -1 | -5 2`.
**Method:** Exact integer arithmetic (Rust function `adjugate`).

### `DETERMINANT`

**In plain words:** The determinant of a square matrix.
**Call:** `=LINALGSMALL.DETERMINANT(a, n)`
**Inputs:** `a`: matrix, n rows and n columns. `n`: number of rows and columns.
**Result:** One whole number.
**Errors:** `#NUM!` when `n` is not a valid size. `#VALUE!` when `a` has the wrong number of entries.
**Example:** `=LINALGSMALL.DETERMINANT({2,1;5,3}, 2)` gives `1`.
**Method:** Exact integer arithmetic (Rust function `determinant`).

### `ECHELON`

**In plain words:** The reduced row echelon form of a matrix.
**Call:** `=LINALGSMALL.ECHELON(a, rows, columns)`
**Inputs:** `a`: matrix of rows by columns. `rows`, `columns`: the size.
**Result:** A matrix of rows by columns. A fraction that is not whole is text, such as `7/6`.
**Errors:** `#NUM!` for a bad size. `#VALUE!` for a wrong number of entries.
**Example:** `=LINALGSMALL.ECHELON({1,2,3;2,4,6}, 2, 3)` gives `1 2 3 | 0 0 0`.
**Method:** Exact rational arithmetic (Rust function `rref`).

### `POLYNOMIAL`

**In plain words:** The coefficients of the characteristic polynomial, highest power first.
**Call:** `=LINALGSMALL.POLYNOMIAL(a, n)`
**Inputs:** `a`: matrix, n rows and n columns. `n`: number of rows and columns.
**Result:** A column of n + 1 coefficients.
**Errors:** `#NUM!` for a bad size. `#VALUE!` for a wrong number of entries.
**Example:** `=LINALGSMALL.POLYNOMIAL({2,1;5,3}, 2)` gives `1 | -5 | 1`.
**Method:** Exact integer arithmetic (Rust function `characteristic_polynomial`).

### `RANK`

**In plain words:** The rank of a matrix.
**Call:** `=LINALGSMALL.RANK(a, rows, columns)`
**Inputs:** `a`: matrix of rows by columns. `rows`, `columns`: the size.
**Result:** One whole number.
**Errors:** `#NUM!` for a bad size. `#VALUE!` for a wrong number of entries.
**Example:** `=LINALGSMALL.RANK({1,2,3;2,4,6}, 2, 3)` gives `1`.
**Method:** Exact rational arithmetic (Rust function `rank`).

### `SOLVE`

**In plain words:** The exact solution of A x = b.
**Call:** `=LINALGSMALL.SOLVE(a, n, b)`
**Inputs:** `a`: matrix, n rows and n columns. `n`: size. `b`: right side, n entries.
**Result:** A column of n numerators, then one positive denominator.
**Errors:** `#NUM!` for a bad size. `#VALUE!` for a wrong number of entries or a matrix with no single solution.
**Example:** `=LINALGSMALL.SOLVE({2,1;5,3}, 2, {1;2})` gives `1 | -1 | 1`.
**Method:** Exact rational arithmetic (Rust function `solve`).

### `INVERSE`

**In plain words:** The exact inverse of a square matrix.
**Call:** `=LINALGSMALL.INVERSE(a, n)`
**Inputs:** `a`: matrix, n rows and n columns. `n`: number of rows and columns, at least 1.
**Result:** A matrix of n rows and n columns. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.INVERSE({1,2;3,4}, 2)` gives `-2 1 | 3/2 -1/2`.
**Method:** Exact arithmetic (Rust function `inverse`).

### `INVERSEDET`

**In plain words:** The exact inverse and the determinant.
**Call:** `=LINALGSMALL.INVERSEDET(a, n)`
**Inputs:** `a`: matrix, n rows and n columns. `n`: number of rows and columns, at least 1.
**Result:** The inverse in n rows, then one row with the determinant in its first cell. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.INVERSEDET({2,1;5,3}, 2)` gives `3 -1 | -5 2 | 1`, where the last row holds the determinant in its first cell.
**Method:** Exact arithmetic (Rust function `inverse_with_determinant`).

### `MATRIXPOWER`

**In plain words:** The square matrix to a whole power.
**Call:** `=LINALGSMALL.MATRIXPOWER(a, n, power)`
**Inputs:** `a`: matrix. `n`: number of rows and columns. `power`: a whole number; a negative power uses the inverse.
**Result:** A matrix of n rows and n columns. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.MATRIXPOWER({1,1;1,0}, 2, 10)` gives `89 55 | 55 34`.
**Method:** Exact arithmetic (Rust function `matrix_power`).

### `TRACE`

**In plain words:** The sum of the diagonal.
**Call:** `=LINALGSMALL.TRACE(a, n)`
**Inputs:** `a`: matrix, n rows and n columns. `n`: number of rows and columns.
**Result:** One whole number. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.TRACE({1,2;3,4}, 2)` gives `5`.
**Method:** Exact arithmetic (Rust function `trace`).

### `TRANSPOSE`

**In plain words:** The transpose of a matrix.
**Call:** `=LINALGSMALL.TRANSPOSE(a, rows, columns)`
**Inputs:** `a`: matrix. `rows`, `columns`: its size.
**Result:** A matrix of columns rows and rows columns. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.TRANSPOSE({1,2,3;4,5,6}, 2, 3)` gives `1 4 | 2 5 | 3 6`.
**Method:** Exact arithmetic (Rust function `transpose`).

### `MULTIPLY`

**In plain words:** The product of two matrices.
**Call:** `=LINALGSMALL.MULTIPLY(a, b, rows, k)`
**Inputs:** `a`: matrix of rows by k. `b`: matrix of k by columns.
**Result:** A matrix of rows rows. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.MULTIPLY({1,2;3,4}, {5,6;7,8}, 2, 2)` gives `19 22 | 43 50`.
**Method:** Exact arithmetic (Rust function `multiply`).

### `IDENTITY`

**In plain words:** The identity matrix.
**Call:** `=LINALGSMALL.IDENTITY(n)`
**Inputs:** `n`: number of rows and columns, at least 1.
**Result:** A matrix of n rows and n columns. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.IDENTITY(2)` gives `1 0 | 0 1`.
**Method:** Exact arithmetic (Rust function `identity`).

### `ISSYMMETRIC`

**In plain words:** The test of symmetry.
**Call:** `=LINALGSMALL.ISSYMMETRIC(a, n)`
**Inputs:** `a`: matrix, n rows and n columns. `n`: number of rows and columns.
**Result:** TRUE or FALSE. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.ISSYMMETRIC({1,2;2,1}, 2)` gives `TRUE`.
**Method:** Exact arithmetic (Rust function `is_symmetric`).

### `ISPOSDEF`

**In plain words:** The exact test for a symmetric positive definite matrix.
**Call:** `=LINALGSMALL.ISPOSDEF(a, n)`
**Inputs:** `a`: matrix, n rows and n columns. `n`: number of rows and columns, at least 1.
**Result:** TRUE or FALSE. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.ISPOSDEF({2,-1;-1,2}, 2)` gives `TRUE`.
**Method:** Exact arithmetic (Rust function `is_positive_definite_exact`).

### `NULLSPACE`

**In plain words:** The basis of the null space, with fractions.
**Call:** `=LINALGSMALL.NULLSPACE(a, rows, columns)`
**Inputs:** `a`: matrix. `rows`, `columns`: its size, at least 1.
**Result:** One row for each basis vector of the null space. When the null space has only zero, one row of zeros. A result cell holds a fraction as text, such as `3/2`, when it is not a whole number.
**Errors:** `#NUM!` when an argument is not valid. `#VALUE!` when the data is wrong, when the matrix is singular (`INVERSE`) or when the columns depend on each other (`LEASTSQUARES`, `PROJECTION`).
**Example:** `=LINALGSMALL.NULLSPACE({1,2,3;2,4,6}, 2, 3)` gives `-2 1 0 | -3 0 1`.
**Method:** Exact arithmetic (Rust function
KIT NOTE, NOT FILE CONTENT: this output was shortened by the kit; the file on disk is whole; show a part with sed -n A,Bp FILE (kit removed 14029 bytes)

## Release notes

The [change log](https://github.com/ricemath/ricemath-linalg-small/blob/main/CHANGELOG.md) lists what is new in each version.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
