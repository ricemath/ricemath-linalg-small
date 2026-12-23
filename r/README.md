# rmathlinalgsmall

Languages: [Rust](../docs/pages/functions.md) | [C](../docs/c-api.md) |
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

It gives the determinant of a square matrix of whole numbers. You need it to know if a matrix has an inverse and if a linear system has one answer.

`a` has `n * n` entries. `n` counts rows and columns.
The result is one decimal string. The determinant of the 0 by 0 matrix is 1.

### solve(a, n, b)

It solves a system of linear equations `A x = b` exactly. You need it when the answers must be exact fractions, not rounded decimals.

`a` has `n * n` entries. `n` counts rows and columns. `b` has `n` entries.
The result is a list with `numerators` and `denominator`, as decimal strings.
The common denominator is positive. The numerators and denominator have no
common factor. Entry `i` of the answer is `numerators[i] / denominator`.
A singular matrix is an error.
The empty solution has no numerators and denominator `"1"`.

### adjugate(a, n)

It gives the adjugate of a square matrix of whole numbers. You need it to write the inverse of a matrix as whole numbers over one determinant.

`a` has `n * n` entries. `n` counts rows and columns.
The result is a vector of decimal strings, row by row.
It exists for a singular matrix too. The adjugate of a 1 by 1 matrix is 1.
The adjugate of the 0 by 0 matrix has no entries.

### characteristic_polynomial(a, n)

It gives the characteristic polynomial of a square matrix of whole numbers. You need it to find the eigenvalues of a matrix.

`a` has `n * n` entries. `n` counts rows and columns.
The result holds the coefficients of `det(x I - A)`, highest power first,
as decimal strings. The first one is `"1"`.
For the 0 by 0 matrix the polynomial is 1.

### rank(a, rows, columns)

It counts the independent rows of a matrix of whole numbers. You need it to know how many of your equations really add information.

`a` has `rows * columns` entries.
The result is the rank over the rationals, as one R integer.
A matrix with `rows` or `columns` equal to 0 has rank 0.

### rref(a, rows, columns)

It reduces a matrix of whole numbers to its reduced row echelon form, with exact fractions. You need it to see which unknowns are free and what each other unknown depends on.

`a` has `rows * columns` entries.
The result is a list with `rank`, `numerators`, and `denominators`.
The rank is an R integer. The other two fields are decimal-string vectors,
row by row. Each fraction is reduced and has a positive denominator.
Zero is `"0"` over `"1"`.
A matrix with `rows` or `columns` equal to 0 has rank 0 and no fractions.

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

Version 0.0.0 adds all six C library functions for R.
It preserves exact integers and fractions and reports errors as R conditions.

## Source and licence

[Source folder](https://github.com/ricemath/ricemath-linalg-small/tree/main/r).
MIT. Copyright (c) 2026 Kevin J. Rice.

<!-- user-page -->
