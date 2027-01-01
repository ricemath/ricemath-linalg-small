# Excel XLL

**Languages:** [Blood](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-linalg-small/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-linalg-small/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-linalg-small/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-linalg-small/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-linalg-small/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-linalg-small/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-linalg-small/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-linalg-small/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-linalg-small/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-linalg-small/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-linalg-small/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-linalg-small/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-linalg-small/blob/main/vb/README.md)

The XLL is an Excel add-in for 64-bit Excel for Windows. It does exact arithmetic on small tables of whole numbers (matrices). It calls the C library of this repository. Each function is a worksheet function (UDF) with the prefix `LINALGSMALL.`.

## Install

Do these steps by hand on your computer. The add-in is never code-signed. Build it from the repository (see Build).

1. Copy `ricemath_linalgsmall.xll` to a trusted folder.
2. Right-click the file. Choose Properties. Tick **Unblock** and press OK. Do this before you add the file.
3. In Excel, choose File > Options > Add-ins. In "Manage", choose Excel Add-ins and press Go.
4. Press Browse. Choose the file. Press OK.

Windows SmartScreen or Excel can show a warning, because the add-in has no signature. The build has no signing step and no certificate placeholder.

Use the Office.js add-in where it exists (web, Mac and Windows). Use the XLL on Windows desktop: it needs no web server and it is faster on large sheets. Both use the same names `LINALGSMALL.<ID>`. Load only one of them.

## Quick start

Put the numbers 3, 8, 4, 6 in A1:B2. Then type this in a cell:

```text
LINALGSMALL.DETERMINANT(A1:B2, 2, 1024)
```

The cell shows `-14`. If an entry is not a whole number, the cell shows `#NUM!`.

## Functions

The first six functions have the scratch argument `work`: a number of bytes (at least 16 times the entries plus 15). All entries are whole numbers up to 2^53. There are no physical units.

| Excel name | Arguments | C function |
|---|---|---|
| `LINALGSMALL.DETERMINANT` | a, n, work | `rm_linalgsmall_determinant` |
| `LINALGSMALL.RANK` | a, rows, columns, work | `rm_linalgsmall_rank` |
| `LINALGSMALL.ECHELON` | a, rows, columns, work | `rm_linalgsmall_rref` |
| `LINALGSMALL.POLYNOMIAL` | a, n, work | `rm_linalgsmall_characteristic_polynomial` |
| `LINALGSMALL.SOLVE` | a, n, b, work | `rm_linalgsmall_solve` |
| `LINALGSMALL.ADJUGATE` | a, n, work | `rm_linalgsmall_adjugate` |
| `LINALGSMALL.INVERSE` | a,rows,columns | `rm_python_inverse` |
| `LINALGSMALL.INVERSE_DETERMINANT` | a,rows,columns | `rm_python_inverse_with_determinant` |
| `LINALGSMALL.POWER` | a,rows,columns,p | `rm_python_matrix_power` |
| `LINALGSMALL.TRACE` | a,rows,columns | `rm_python_trace` |
| `LINALGSMALL.TRANSPOSE` | a,rows,columns | `rm_python_transpose` |
| `LINALGSMALL.MULTIPLY` | a,rows,columns,b | `rm_python_multiply` |
| `LINALGSMALL.IDENTITY` | n | `rm_python_identity` |
| `LINALGSMALL.IS_SYMMETRIC` | a,rows,columns | `rm_python_is_symmetric` |
| `LINALGSMALL.IS_POSITIVE_DEFINITE` | a,rows,columns | `rm_python_is_positive_definite_exact` |
| `LINALGSMALL.NULLSPACE` | a,rows,columns | `rm_python_nullspace` |
| `LINALGSMALL.NULLSPACE_INTEGER` | a,rows,columns | `rm_python_nullspace_integer` |
| `LINALGSMALL.COLUMN_SPACE` | a,rows,columns | `rm_python_column_space` |
| `LINALGSMALL.ROW_SPACE` | a,rows,columns | `rm_python_row_space` |
| `LINALGSMALL.RANK_NULLITY` | a,rows,columns | `rm_python_rank_nullity` |
| `LINALGSMALL.SOLVE_GENERAL` | a,rows,columns,b | `rm_python_solve_general` |
| `LINALGSMALL.LEAST_SQUARES` | a,rows,columns,b | `rm_python_least_squares_exact` |
| `LINALGSMALL.RESIDUAL` | a,rows,columns,b,x | `rm_python_residual_exact` |
| `LINALGSMALL.PROJECTION` | a,rows,columns | `rm_python_projection_matrix` |

- `DETERMINANT`: the exact determinant of a square matrix, one number.
- `RANK`: the rank over the rationals, one whole number.
- `ECHELON`: the rank, then the numerator and the denominator of each entry of the reduced row echelon form, in one row.
- `POLYNOMIAL`: the coefficients of the characteristic polynomial, highest power first, in one row.
- `SOLVE`: the numerators of the solution, then the common denominator, in one row. `b` has n entries.
- `ADJUGATE`: the adjugate, row by row, in one row.

The Excel error codes of the C API are `#VALUE!` = 15 and `#NUM!` = 36. The C status numbers are in [c-api.md](c-api.md).

## Exact matrix functions

These 18 functions call the `rm_python_*` functions of the C header. They need no scratch argument.
All entries are whole numbers up to 2^53. There are no physical units. A range of `b` or `x` is read row by row.
The result is one row. The first number is the primary count of the C function (the rank, the
number of basis vectors, or 1 or 0 for a yes or no answer; for the others it is 0).
It is followed by the numerator and the denominator of each fraction that the function writes, row by row.
`x` is the trial solution: its numerators, then its denominators, in one range.
A numerator or a denominator above 2^53 gives `#NUM!`. Invalid input gives `#NUM!`, and a wrong length gives `#VALUE!`.

### LINALGSMALL.INVERSE

**In plain words:** The exact inverse of a square matrix, as fractions.

**Inputs:** a,rows,columns. C function: `rm_python_inverse`. No physical units.

**Result:** one row: the count, then the numerator and the denominator of each fraction.

**Example:** `LINALGSMALL.INVERSE({2,1;1,3}, 2, 2)` gives the row of numbers `0 3 5 -1 5 -1 5 2 5` (the count, then a numerator and a denominator for each fraction). The harness replays the fixture rows of `tests/fixtures/spaces.tsv` and checks one invalid input for each function (`excel-xll/tests/spaces.h`).

### LINALGSMALL.INVERSE_DETERMINANT

**In plain words:** The inverse and the determinant.

**Inputs:** a,rows,columns. C function: `rm_python_inverse_with_determinant`. No physical units.

**Result:** one row: the count, then the numerator and the denominator of each fraction.

**Example:** `LINALGSMALL.INVERSE_DETERMINANT({2,1;1,3}, 2, 2)` gives the row of numbers `0 3 5 -1 5 -1 5 2 5 5 1` (the count, then a numerator and a denominator for each fraction). The harness replays the fixture rows of `tests/fixtures/spaces.tsv` and checks one invalid input for each function (`excel-xll/tests/spaces.h`).

### LINALGSMALL.POWER

**In plain words:** A square matrix to an integer power; a negative power uses the inverse.

**Inputs:** a,rows,columns,p. C function: `rm_python_matrix_power`. No physical units.

**Result:** one row: the count, then the numerator and the denominator of each fraction.

**Example:** `LINALGSMALL.POWER({2,1;1,3}, 2, 2, -2)` gives the row of numbers `0 2 5 -1 5 -1 5 1 5` (the count, then a numerator and a denominator for each fraction). The harness replays the fixture rows of `tests/fixtures/spaces.tsv` and checks one invalid input for each function (`excel-xll/tests/spaces.h`).

### LINALGSMALL.TRACE

**In plain words:** The sum of the diagonal.

**Inputs:** a,rows,columns. C function: `rm_python_trace`. No physical units.

**Result:** one row: the count, then the numerator and the denominator of each fraction.

**Example:** `LINALGSMALL.TRACE({2,1;1,3}, 2, 2)` gives the row of numbers `0 5 1` (the count, then a numerator and a denominator for each fraction). The harness replays the fixture rows of `tests/fixtures/spaces.tsv` and checks one invalid input for each function (`excel-xll/tests/spaces.h`).

### LINALGSMALL.TRANSPOSE

**In plain words:** The transpose.

**Inputs:** a,rows,columns. C function: `rm_python_transpose`. No physical units.

**Result:** one row: the count, then the numerator and the denominator of each fraction.

**Example:** `LINALGSMALL.TRANSPOSE({2,1;1,3}, 2, 2)` gives the row of numbers `0 2 1 1 1 1 1 3 1` (the count, then a numerator and a denominator for each fraction). The harness replays the fixture rows of `tests/fixtures/spaces.tsv` and checks one invalid input for each function (`excel-xll/tests/spaces.h`).

### LINALGSMALL.MULTIPLY

**In plain words:** The product of an `r` by `k` and a `k` by `c` matrix, in `i128`.

**Inputs:** a,rows,columns,b. C function: `rm_python_multiply`. No physical units.

**Result:** one row: the count, then the numerator and the denominator of each fraction.

**Example:** `LINALGSMALL.MULTIPLY({2,1;1,3}, 2, 2, {0,1;1,0})` gives the row of numbers `0 1 1 2 1 3 1 1 1` (the count, then a numerator and a denominator for each fraction). The harness replays the fixture rows of `tests/fixtures/spaces.tsv` and checks one invalid input for each function (`excel-xll/tests/spaces.h`).

### LINALGSMALL.IDENTITY

**In plain words:** The identity matrix.

**Inputs:** n. C function: `rm_python_identity`. No physical units.

**Result:** one row: the count, then the numerator and the denominator of each fraction.

**Example:** `LINALGSMALL.IDENTITY(2)` gives the row of numbers `0 1 1 0 1 0 1 1 1` (the count, then a numerator and a denominator for each fraction). The harness replays the fixture rows of `tests/fixtures/spaces.tsv` and checks one invalid input for each function (`excel-xll/tests/spaces.h`).

### LINALGSMALL.IS_SYMMETRIC

**In plain words:** Whether a square matrix equals its transpose.

**Inputs:** a,rows,columns. C function: `rm_python_is_symmetric`. No physical units.

**Result:** one row: the count, then the numerator and the denominator of each fraction.

**Example:** `LINALGSMALL.IS_SYMMETRIC({2,1;1,3}, 2, 2)` gives the row of numbers `1` (the count, then a numerator and a denominator for each fraction). The harness replays the fixture rows of `tests/fixtures/spaces.tsv` and checks one invalid input for each function (`excel-xll/tests/spaces.h`).

### LINALGSMALL.IS_POSITIVE_DEFINITE

**In plain words:** Whether a matrix is symmetric positive definite, with no tolerance.

**Inputs:** a,rows,columns. C function: `rm_python_is_positive_definite_exact`. No physical units.

**Result:** one row: the count, then the numerator and the denominator of each fraction.

**Example:** `LINALGSMALL.IS_POSITIVE_DEFINITE({2,1;1,3}, 2, 2)` gives the row of numbers `1` (the count, then a numerator and a denominator for each fraction). The harness replays the fixture rows of `tests/fixtures/spaces.tsv` and checks one invalid input for each function (`excel-xll/tests/spaces.h`).

### LINALGSMALL.NULLSPACE

**In plain words:** A basis of the null space, as fractions. Gives the nullity.

**Inputs:** a,rows,columns. C function: `rm_python_nullspace`. No physical units.

**Result:** one row: the count, then the numerator and the denominator of each fraction.

**Example:** `LINALGSMALL.NULLSPACE({1,2;2,4}, 2, 2)` gives the row of numbers `1 -2 1 1 1` (the count, then a numerator and a denominator for each fraction). The harness replays the fixture rows of `tests/fixtures/spaces.tsv` and checks one invalid input for each function (`excel-xll/tests/spaces.h`).

### LINALGSMALL.NULLSPACE_INTEGER

**In plain words:** The null space basis with whole numbers.

**Inputs:** a,rows,columns. C function: `rm_python_nullspace_integer`. No physical units.

**Result:** one row: the count, then the numerator and the denominator of each fraction.

**Example:** `LINALGSMALL.NULLSPACE_INTEGER({1,2;2,4}, 2, 2)` gives the row of numbers `1 -2 1 1 1` (the count, then a numerator and a denominator for each fraction). The harness replays the fixture rows of `tests/fixtures/spaces.tsv` and checks one invalid input for each function (`excel-xll/tests/spaces.h`).

### LINALGSMALL.COLUMN_SPACE

**In plain words:** A basis of the column space: the pivot columns of `a`. Gives the rank.

**Inputs:** a,rows,columns. C function: `rm_python_column_space`. No physical units.

**Result:** one row: the count, then the numerator and the denominator of each fraction.

**Example:** `LINALGSMALL.COLUMN_SPACE({2,1;1,3}, 2, 2)` gives the row of numbers `2 2 1 1 1 1 1 3 1` (the count, then a numerator and a denominator for each fraction). The harness replays the fixture rows of `tests/fixtures/spaces.tsv` and checks one invalid input for each function (`excel-xll/tests/spaces.h`).

### LINALGSMALL.ROW_SPACE

**In plain words:** A basis of the row space: the non-zero rows of the reduced form. Gives the rank.

**Inputs:** a,rows,columns. C function: `rm_python_row_space`. No physical units.

**Result:** one row: the count, then the numerator and the denominator of each fraction.

**Example:** `LINALGSMALL.ROW_SPACE({1,2;2,4}, 2, 2)` gives the row of numbers `1 1 1 2 1` (the count, then a numerator and a denominator for each fraction). The harness replays the fixture rows of `tests/fixtures/spaces.tsv` and checks one invalid input for each function (`excel-xll/tests/spaces.h`).

### LINALGSMALL.RANK_NULLITY

**In plain words:** The rank and the nullity.

**Inputs:** a,rows,columns. C function: `rm_python_rank_nullity`. No physical units.

**Result:** one row: the count, then the numerator and the denominator of each fraction.

**Example:** `LINALGSMALL.RANK_NULLITY({1,2;2,4}, 2, 2)` gives the row of numbers `1 1 1` (the count, then a numerator and a denominator for each fraction). The harness replays the fixture rows of `tests/fixtures/spaces.tsv` and checks one invalid input for each function (`excel-xll/tests/spaces.h`).

### LINALGSMALL.SOLVE_GENERAL

**In plain words:** The general solution of `A x = b`: a particular solution (free unknowns 0) and a null space basis, or `Inconsistent`.

**Inputs:** a,rows,columns,b. C function: `rm_python_solve_general`. No physical units.

**Result:** one row: the count, then the numerator and the denominator of each fraction.

**Example:** `LINALGSMALL.SOLVE_GENERAL({2,1;1,3}, 2, 2, {1;2})` gives the row of numbers `1 1 5 3 5` (the count, then a numerator and a denominator for each fraction). The harness replays the fixture rows of `tests/fixtures/spaces.tsv` and checks one invalid input for each function (`excel-xll/tests/spaces.h`).

### LINALGSMALL.LEAST_SQUARES

**In plain words:** The exact least-squares solution from the normal equations `A'A x = A'b`.

**Inputs:** a,rows,columns,b. C function: `rm_python_least_squares_exact`. No physical units.

**Result:** one row: the count, then the numerator and the denominator of each fraction.

**Example:** `LINALGSMALL.LEAST_SQUARES({1,0;0,1;1,1}, 3, 2, {1;2;4})` gives the row of numbers `0 4 3 7 3` (the count, then a numerator and a denominator for each fraction). The harness replays the fixture rows of `tests/fixtures/spaces.tsv` and checks one invalid input for each function (`excel-xll/tests/spaces.h`).

### LINALGSMALL.RESIDUAL

**In plain words:** The residual `b - A x` and its squared norm.

**Inputs:** a,rows,columns,b,x. C function: `rm_python_residual_exact`. No physical units.

**Result:** one row: the count, then the numerator and the denominator of each fraction.

**Example:** `LINALGSMALL.RESIDUAL({1,0;0,1;1,1}, 3, 2, {1;2;4}, {1,1,1,1})` gives the row of numbers `0 0 1 1 1 2 1 5 1` (the count, then a numerator and a denominator for each fraction). The harness replays the fixture rows of `tests/fixtures/spaces.tsv` and checks one invalid input for each function (`excel-xll/tests/spaces.h`).

### LINALGSMALL.PROJECTION

**In plain words:** The projection matrix `A (A'A)^-1 A'`.

**Inputs:** a,rows,columns. C function: `rm_python_projection_matrix`. No physical units.

**Result:** one row: the count, then the numerator and the denominator of each fraction.

**Example:** `LINALGSMALL.PROJECTION({2,1;1,3}, 2, 2)` gives the row of numbers `0 1 1 0 1 0 1 1 1` (the count, then a numerator and a denominator for each fraction). The harness replays the fixture rows of `tests/fixtures/spaces.tsv` and checks one invalid input for each function (`excel-xll/tests/spaces.h`).

## Errors

- `#NUM!`: an entry is not a whole number, an entry is above 2^53, a count is negative, the scratch is too large, or the C library reports invalid input or overflow.
- `#VALUE!`: the size does not match the range, or any other C status.

## Build

The build steps are in the Technical notes. The output is `target/xll/ricemath_linalgsmall.xll`. It needs mingw-w64, the Rust target `x86_64-pc-windows-gnu`, and wine.

## The declarations

The Excel C API declarations in `excel-xll/src/xll_abi.h` are our own text, written from the public reference. No Microsoft SDK file is in the tree, and none is fetched. The size checks in the source pin the layout of the types.

## Example

The harness prints three results of different functions and one `#NUM!` case, with 12 significant digits.

<!-- expected output of the XLL harness example -->
```text
LINALGSMALL.DETERMINANT({3,8;4,6}, 2) = -14
LINALGSMALL.RANK({1,2;2,4}, 2, 2) = 1
LINALGSMALL.POLYNOMIAL({3,8;4,6}, 2) = 1 -9 -14
LINALGSMALL.DETERMINANT({1.5,0;0,1}, 2) = #NUM!
```

## Release notes

The [change log](https://github.com/ricemath/ricemath-linalg-small/blob/main/CHANGELOG.md) lists what is new in each version.

## Technical notes

### Build

The gate builds the XLL. Run `tools/gate.sh`.

### Lint and tests

- The C code builds with `-Wall -Wextra -Wpedantic -Werror` and more flags (see `tools/gate.sh`).
- `clang-tidy` and `cppcheck` check `excel-xll/src/xll.c` and `excel-xll/tests/harness.c`.
- The harness plays the Excel host. It runs under wine in the prefix `target/xll/wine`. The DLL overrides are `WINEDLLOVERRIDES="mscoree,mshtml="`.
- A lint exception is written as `// NOLINT(<check>): <reason>`.
- The harness replays every fixture row and checks this document: it names every Excel id, and the example below equals the XLL output.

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
