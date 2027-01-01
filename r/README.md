# rmathlinalgsmall

**Languages:** [Blood](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-linalg-small/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-linalg-small/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-linalg-small/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-linalg-small/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-linalg-small/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-linalg-small/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-linalg-small/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-linalg-small/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-linalg-small/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-linalg-small/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-linalg-small/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-linalg-small/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-linalg-small/blob/main/vb/README.md)
[JavaScript and TypeScript](../wasm/js/README.md) | [Python](../python/README.md) | R | [C# and .NET](../csharp/README.md)

Exact linear algebra for small integer matrices. The package calls the C library.
It gives exact answers and never rounds.

## Install

Install from the full source repository on Linux.
You need R, a C99 compiler, Rust 1.85 or later, and Cargo on PATH.
The build uses no network. Run this from the repository root:

```sh
R CMD INSTALL r
```

The package links the C library into its R extension.
It needs no shared library search path at run time.
Keep `r/`, `capi/`, and the Rust source in the same checkout for the build.
A standalone R source archive is not supplied.

## Example

```r
library(rmathlinalgsmall)
a <- c(3, 8, 4, 6)
cat(rmathlinalgsmall::determinant(a, 2), "\n", sep = "")
```

Output:

```text
-14
```

Use the package prefix as shown. R has other functions named `solve`, `rank`
and `determinant`.

## Inputs and results

All inputs are dimensionless integers. There are no physical units.
Give each matrix as a flat vector, row by row. R matrix objects are not accepted.
Use decimal strings for entries from -9223372036854775808 to 9223372036854775807.
For example, use `"9223372036854775807"` to keep every digit.
Ordinary R integer and numeric vectors are also accepted.
Numeric entries must be whole numbers with absolute value at most `2^53 - 1`.
Use strings above that limit. Missing values are errors.

Dimensions count rows and columns. Each must be one nonnegative integer
at most 2147483647. Zero is allowed.
The package owns the scratch and output buffers.
Results and inner values must fit in signed 128 bits.
Integer results are decimal strings, so R keeps every digit.

### determinant(a, n)

**In plain words:** It gives the determinant of a square matrix of whole numbers. You need it to know if a matrix has an inverse and if a linear system has one answer.

`a` has `n * n` entries. `n` counts rows and columns.
The result is one decimal string. The determinant of the 0 by 0 matrix is 1.

### solve(a, n, b)

**In plain words:** It solves a system of linear equations `A x = b` exactly. You need it when the answers must be exact fractions, not rounded decimals.

`a` has `n * n` entries. `n` counts rows and columns. `b` has `n` entries.
The result is a list with `numerators` and `denominator`, as decimal strings.
The common denominator is positive. The numerators and denominator have no
common factor. Entry `i` of the answer is `numerators[i] / denominator`.
A singular matrix is an error.
The empty solution has no numerators and denominator `"1"`.

### adjugate(a, n)

**In plain words:** It gives the adjugate of a square matrix of whole numbers. You need it to write the inverse of a matrix as whole numbers over one determinant.

`a` has `n * n` entries. `n` counts rows and columns.
The result is a vector of decimal strings, row by row.
It exists for a singular matrix too. The adjugate of a 1 by 1 matrix is 1.
The adjugate of the 0 by 0 matrix has no entries.

### characteristic_polynomial(a, n)

**In plain words:** It gives the characteristic polynomial of a square matrix of whole numbers. You need it to find the eigenvalues of a matrix.

`a` has `n * n` entries. `n` counts rows and columns.
The result holds the coefficients of `det(x I - A)`, highest power first,
as decimal strings. The first one is `"1"`.
For the 0 by 0 matrix the polynomial is 1.

### rank(a, rows, columns)

**In plain words:** It counts the independent rows of a matrix of whole numbers. You need it to know how many of your equations really add information.

`a` has `rows * columns` entries.
The result is the rank over the rationals, as one R integer.
A matrix with `rows` or `columns` equal to 0 has rank 0.

### rref(a, rows, columns)

**In plain words:** It reduces a matrix of whole numbers to its reduced row echelon form, with exact fractions. You need it to see which unknowns are free and what each other unknown depends on.

`a` has `rows * columns` entries.
The result is a list with `rank`, `numerators`, and `denominators`.
The rank is an R integer. The other two fields are decimal-string vectors,
row by row. Each fraction is reduced and has a positive denominator.
Zero is `"0"` over `"1"`.
A matrix with `rows` or `columns` equal to 0 has rank 0 and no fractions.

### `inverse(a, n)`

**In plain words:** The exact inverse of a square matrix, as fractions.

**Call:** `inverse(a, n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | vector or integer | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** a list with `numerators` and `denominators` (decimal strings) of the inverse in row order.

**Errors:** `Length` when the matrix is not square or the length is wrong. `InvalidInput` for a singular matrix. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```r
print(inverse(c(2, 1, 5, 3), 2)$numerators[1])
```

Output: `"3"`.

### `inverse_with_determinant(a, n)`

**In plain words:** The inverse and the determinant.

**Call:** `inverse_with_determinant(a, n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | vector or integer | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** The inverse as a list with `numerators` and `denominators` (decimal strings), and the determinant as a decimal string.

**Errors:** As `inverse`. Fix: give a matrix and sizes that fit the function.

**Example:**

```r
print(inverse_with_determinant(c(2, 0, 0, 2), 2)$determinant)
```

Output: `"4"`.

### `matrix_power(a, n, power)`

**In plain words:** A square matrix to an integer power; a negative power uses the inverse.

**Call:** `matrix_power(a, n, power)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | vector or integer | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `n` | integer | none | Number of rows and columns. | At least 0. |
| `power` | integer | none | The power. | A whole number. A negative power uses the inverse. |

**Result:** a list with `numerators` and `denominators` (decimal strings) of the matrix to the power, in row order.

**Errors:** `Length` for a wrong size. `InvalidInput` for a negative power of a singular matrix. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```r
print(matrix_power(c(1, 1, 0, 1), 2, 2)$numerators[2])
```

Output: `"2"`.

### `trace(a, n)`

**In plain words:** The sum of the diagonal.

**Call:** `trace(a, n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | vector or integer | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** The sum of the diagonal, as a decimal string.

**Errors:** `Length` when the matrix is not square. `Overflow` when the sum is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```r
print(trace(c(1, 2, 3, 4), 2))
```

Output: `"5"`.

### `transpose(a, rows, columns)`

**In plain words:** The transpose.

**Call:** `transpose(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | vector or integer | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** a character vector of decimal strings of the transpose, with `columns` rows, in row order.

**Errors:** `Length` when the array length is not `rows * columns`. Fix: give a matrix and sizes that fit the function.

**Example:**

```r
print(transpose(c(1, 2, 3, 4, 5, 6), 2, 3)[2])
```

Output: `"4"`.

### `multiply(a, rows, k, b, columns)`

**In plain words:** The product of an `r` by `k` and a `k` by `c` matrix, in `i128`.

**Call:** `multiply(a, rows, k, b, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | vector or integer | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `k` | integer | none | Columns of `a` and rows of `b`. | At least 0. |
| `b` | vector or integer | none | The right matrix in row order. | Length `k * columns`. Each entry fits in 64 bits. |
| `columns` | integer | none | Number of columns of `b`. | At least 0. |

**Result:** a character vector of decimal strings of the product, `rows` by `columns`, in row order. Here `a` has `k` columns.

**Errors:** `Length` when a size is wrong. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```r
print(multiply(c(1, 2), 1, 2, c(3, 4), 1))
```

Output: `"11"`.

### `identity(n)`

**In plain words:** The identity matrix.

**Call:** `identity(n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `n` | integer | none | Size of the identity matrix. | At least 0. |

**Result:** a character vector of decimal strings of the identity matrix in row order.

**Errors:** `InvalidInput` when `n` is negative. Fix: give a matrix and sizes that fit the function.

**Example:**

```r
print(identity(2)[1])
```

Output: `"1"`.

### `is_symmetric(a, n)`

**In plain words:** Whether a square matrix equals its transpose.

**Call:** `is_symmetric(a, n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | vector or integer | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** `TRUE` or `FALSE`: true when the matrix equals its transpose.

**Errors:** `Length` when the matrix is not square. Fix: give a matrix and sizes that fit the function.

**Example:**

```r
print(is_symmetric(c(1, 2, 2, 1), 2))
```

Output: `TRUE`.

### `is_positive_definite_exact(a, n)`

**In plain words:** Whether a matrix is symmetric positive definite, with no tolerance.

**Call:** `is_positive_definite_exact(a, n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | vector or integer | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** `TRUE` or `FALSE`: true when the matrix is symmetric and positive definite.

**Errors:** `Length` when the matrix is not square. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```r
print(is_positive_definite_exact(c(2, 0, 0, 2), 2))
```

Output: `TRUE`.

### `nullspace(a, rows, columns)`

**In plain words:** A basis of the null space, as fractions. Gives the nullity.

**Call:** `nullspace(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | vector or integer | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** A basis of the null space as a list with `numerators` and `denominators` (decimal strings), one vector of `columns` entries after another, and the nullity.

**Errors:** `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```r
print(nullspace(c(1, 1), 1, 2)$nullity)
```

Output: `1`.

### `nullspace_integer(a, rows, columns)`

**In plain words:** The null space basis with whole numbers.

**Call:** `nullspace_integer(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | vector or integer | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** A null space basis of whole numbers with no common factor in a vector, and the nullity.

**Errors:** `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```r
print(nullspace_integer(c(1, 1), 1, 2)$basis[1])
```

Output: `"-1"`.

### `column_space(a, rows, columns)`

**In plain words:** A basis of the column space: the pivot columns of `a`. Gives the rank.

**Call:** `column_space(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | vector or integer | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** The pivot columns as whole numbers, and the rank.

**Errors:** `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```r
print(column_space(c(1, 2, 2, 4), 2, 2)$rank)
```

Output: `1`.

### `row_space(a, rows, columns)`

**In plain words:** A basis of the row space: the non-zero rows of the reduced form. Gives the rank.

**Call:** `row_space(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | vector or integer | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** The nonzero rows of the reduced row echelon form as a list with `numerators` and `denominators` (decimal strings), and the rank.

**Errors:** `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```r
print(row_space(c(1, 2, 2, 4), 2, 2)$rank)
```

Output: `1`.

### `rank_nullity(a, rows, columns)`

**In plain words:** The rank and the nullity.

**Call:** `rank_nullity(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | vector or integer | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** The rank and the nullity.

**Errors:** `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```r
print(rank_nullity(c(1, 2, 2, 4), 2, 2)$nullity)
```

Output: `1`.

### `solve_general(a, rows, columns, b)`

**In plain words:** The general solution of `A x = b`: a particular solution (free unknowns 0) and a null space basis, or `Inconsistent`.

**Call:** `solve_general(a, rows, columns, b)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | vector or integer | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |
| `b` | vector or integer | none | The right side. | Length `rows`. Each entry fits in 64 bits. |

**Result:** One particular solution and a null space basis as a list with `numerators` and `denominators` (decimal strings). There is no result (empty, NULL or undef) when the system has no solution.

**Errors:** `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```r
print(solve_general(c(2), 1, 1, c(3))$particular$numerators)
```

Output: `"3"`.

### `least_squares_exact(a, rows, columns, b)`

**In plain words:** The exact least-squares solution from the normal equations `A'A x = A'b`.

**Call:** `least_squares_exact(a, rows, columns, b)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | vector or integer | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |
| `b` | vector or integer | none | The right side. | Length `rows`. Each entry fits in 64 bits. |

**Result:** a list with `numerators` and `denominators` (decimal strings) of the exact least-squares solution, one for each column.

**Errors:** `InvalidInput` when the matrix has no full column rank. `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```r
print(least_squares_exact(c(1, 1), 2, 1, c(1, 3))$numerators)
```

Output: `"2"`.

### `residual_exact(a, rows, columns, b, x)`

**In plain words:** The residual `b - A x` and its squared norm.

**Call:** `residual_exact(a, rows, columns, b, x)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | vector or integer | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |
| `b` | vector or integer | none | The right side. | Length `rows`. Each entry fits in 64 bits. |
| `x` | vector or integer | none | One fraction for each column. | Length `columns`. |

**Result:** The residual `b - A x` as a list with `numerators` and `denominators` (decimal strings), and its squared length as one fraction.

**Errors:** `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```r
print(residual_exact(c(1), 1, 1, c(3), list(numerators = "2", denominators = "1"))$squared_norm$numerator)
```

Output: `"1"`.

### `projection_matrix(a, rows, columns)`

**In plain words:** The projection matrix `A (A'A)^-1 A'`.

**Call:** `projection_matrix(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | vector or integer | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** a list with `numerators` and `denominators` (decimal strings) of the projection onto the column space, `rows` by `rows`, in row order.

**Errors:** `InvalidInput` when the matrix has no full column rank. `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```r
print(projection_matrix(c(1, 0), 2, 1)$numerators[1])
```

Output: `"1"`.

## Errors

An error states the argument and the rule it broke.
C library errors also show the numeric status: 1 means invalid input,
2 means a length error, 3 means overflow, 4 means a null pointer,
and 5 means an internal error.
For example, `a: wrong length` means the number of entries does not match
the dimensions. A singular solve says `a: the matrix is singular`.
An overflow says that a value does not fit.

Catch the error with `tryCatch` if you want to continue:

```r
tryCatch(rmathlinalgsmall::determinant(character(), 1),
         error = function(e) cat(conditionMessage(e), "\n"))
```

## Release notes

Version 0.1.0 adds all six C library functions for R.
It preserves exact integers and fractions and reports errors as R conditions.

## Source and licence

[Source folder](https://github.com/ricemath/ricemath-linalg-small/tree/main/r).
MIT. Copyright (c) 2026 Kevin J. Rice.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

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
