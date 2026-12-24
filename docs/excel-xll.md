# Excel XLL

**Languages:** [Rust](pages/functions.md) | [C](c-api.md) | [Go](go.md) | [Excel XLL](excel-xll.md)

The XLL is an Excel add-in for 64-bit Excel for Windows. It does exact arithmetic on small tables of whole numbers (matrices). It calls the C library of this repository. Each function is a worksheet function (UDF) with the prefix `LINALGSMALL.`.

## Install

These steps are for the owner of the PC. The add-in is never signed (owner decision D55). It is not published. Build it from the repository (see Build).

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

Each function has the scratch argument `work`: a number of bytes (at least 16 times the entries plus 15). All entries are whole numbers up to 2^53. There are no physical units.

| Excel name | Arguments | C function |
|---|---|---|
| `LINALGSMALL.DETERMINANT` | a, n, work | `rm_linalgsmall_determinant` |
| `LINALGSMALL.RANK` | a, rows, columns, work | `rm_linalgsmall_rank` |
| `LINALGSMALL.ECHELON` | a, rows, columns, work | `rm_linalgsmall_rref` |
| `LINALGSMALL.POLYNOMIAL` | a, n, work | `rm_linalgsmall_characteristic_polynomial` |
| `LINALGSMALL.SOLVE` | a, n, b, work | `rm_linalgsmall_solve` |
| `LINALGSMALL.ADJUGATE` | a, n, work | `rm_linalgsmall_adjugate` |

- `DETERMINANT`: the exact determinant of a square matrix, one number.
- `RANK`: the rank over the rationals, one whole number.
- `ECHELON`: the rank, then the numerator and the denominator of each entry of the reduced row echelon form, in one row.
- `POLYNOMIAL`: the coefficients of the characteristic polynomial, highest power first, in one row.
- `SOLVE`: the numerators of the solution, then the common denominator, in one row. `b` has n entries.
- `ADJUGATE`: the adjugate, row by row, in one row.

The Excel error codes of the C API are `#VALUE!` = 15 and `#NUM!` = 36. The C status numbers are in [c-api.md](c-api.md).

## Errors

- `#NUM!`: an entry is not a whole number, an entry is above 2^53, a count is negative, the scratch is too large, or the C library reports invalid input or overflow.
- `#VALUE!`: the size does not match the range, or any other C status.

## Build

The gate builds the XLL. Run `tools/gate.sh`. The output is `target/xll/ricemath_linalgsmall.xll`. It needs mingw-w64, the Rust target `x86_64-pc-windows-gnu`, and wine.

## The declarations

The Excel C API declarations in `excel-xll/src/xll_abi.h` are our own text, written from the public reference. No Microsoft SDK file is in the tree, and none is fetched. The size checks in the source pin the layout of the types.

## Lint and tests

- The C code builds with `-Wall -Wextra -Wpedantic -Werror` and more flags (see `tools/gate.sh`).
- `clang-tidy` and `cppcheck` check `excel-xll/src/xll.c` and `excel-xll/tests/harness.c`.
- The harness plays the Excel host. It runs under wine in the prefix `target/xll/wine`. The DLL overrides are `WINEDLLOVERRIDES="mscoree,mshtml="`.
- A lint exception is written as `// NOLINT(<check>): <reason>`.
- The harness replays every fixture row and checks this document: it names every Excel id, and the example below equals the XLL output.

## Example

The harness prints three results of different functions and one `#NUM!` case, with 12 significant digits.

<!-- expected output of the XLL harness example -->
```text
LINALGSMALL.DETERMINANT({3,8;4,6}, 2) = -15
LINALGSMALL.RANK({1,2;2,4}, 2, 2) = 1
LINALGSMALL.POLYNOMIAL({3,8;4,6}, 2) = 1 -9 -14
LINALGSMALL.DETERMINANT({1.5,0;0,1}, 2) = #NUM!
```

Help: https://justanyone.com

<!-- user-page -->
