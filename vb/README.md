# ricemath-linalg-small for Visual Basic

**Languages:** [Blood](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-linalg-small/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-linalg-small/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-linalg-small/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-linalg-small/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-linalg-small/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-linalg-small/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-linalg-small/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-linalg-small/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-linalg-small/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-linalg-small/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-linalg-small/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-linalg-small/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-linalg-small/blob/main/vb/README.md)

Exact linear algebra for small integer matrices. Find determinants, solve systems,
and reduce matrices with exact fractions. Results do not round. An exact result
or inner value outside signed 128-bit range gives an error.
Visual Basic has no code of its own in this package. A Visual Basic program calls the
C# assembly `RiceMath.LinalgSmall`, and the assembly calls the C library.

This page is for VB.NET with .NET 10 or newer. VBA in Office is not covered.
For Excel, use the [Excel](../docs/excel.md) page.

## Install

`dotnet add package RiceMath.LinalgSmall --version 0.1.0`

If the registry does not have this version, build it from the source. Install the .NET 10 SDK and Rust first.
Run these commands from the top folder of the download. They need no network.

```sh
cargo build --offline --locked --release -p ricemath-linalg-small-capi
```

Add a project reference to the C# project in your `.vbproj` file.
Change the path to fit your folders:

```xml
<ItemGroup>
  <ProjectReference Include="csharp/src/RiceMath.LinalgSmall.csproj" />
</ItemGroup>
```

Set the environment variable `RICEMATH_LINALG_SMALL_LIB` to the full path of the C library
that `cargo build` made. It is in `target/release/`.
On Linux its name is `libricemath_linalg_small_capi.so`.
On macOS it is `libricemath_linalg_small_capi.dylib`.
On Windows it is `ricemath_linalg_small_capi.dll`.

## Example

Save this complete example as `Program.vb`:

```vb
Imports RiceMath.LinalgSmall

Module Program
    Sub Main()
        Dim a As Long() = {3, 8, 4, 6}
        Console.WriteLine(LinalgSmall.Determinant(a, 2))
        Try
            LinalgSmall.Solve(New Long() {0}, 1, New Long() {1})
        Catch ex As LinalgException
            Console.WriteLine($"{ex.Kind} {ex.Argument} {ex.Reason}")
        End Try
    End Sub
End Module
```

Run it on Linux from the folder of your project:

```sh
RICEMATH_LINALG_SMALL_LIB="$PWD/target/release/libricemath_linalg_small_capi.so" dotnet run
```

Output:

```text
-14
Input a the matrix is singular
```

## Inputs and results

All values have no physical units. Pass matrix entries as a `Long()` array in row order.
Each entry is a signed 64-bit integer. Dimensions are nonnegative `Integer` values.
The array length must equal the product of the dimensions.
This library has no standard deviation, no note, no `Single` form, and no uncertain form.

Large results are `Int128` values. `Rational` has `Numerator` and a positive `Denominator`.
Fractions are reduced. Zero is 0/1. `Solution`, `RowReduction` and `Counted` have field names.
`Int128` converts to `System.Numerics.BigInteger` with `CType`.

## Errors

Catch `LinalgException`. Its `Kind` is the enum `LinalgErrorKind`. Its `Argument`
and `Reason` keep the fields of the C error detail. The message has all three fields.
The kinds are `Input`, `Length`, `Overflow`, `NullPointer` and `Internal`.
The example above prints the kind, the argument and the reason of a singular matrix.

## Functions

All functions below are shared members of `LinalgSmall`. The C names have the
prefix `rm_linalgsmall_` or `rm_python_`. All header functions have a function.
There is no float form and no callback in the header.

| Visual Basic function | C function | Inputs | Result |
|---|---|---|---|
| `Determinant(a, n)` | `rm_linalgsmall_determinant` | Square `a`, dimension `n` | One number that tells how a matrix scales area or volume, and if it has an inverse. Returns `Int128`. The empty determinant is 1. |
| `Solve(a, n, b)` | `rm_linalgsmall_solve` | Square `a`, dimension `n`, right side `b` of length `n` | The answer of `A x = b` as a `Solution`. `Numerators` has `n` integers. `Denominator` is their positive common denominator. Their common <<cut 15 chars by kit>>
| `Adjugate(a, n)` | `rm_linalgsmall_adjugate` | Square `a`, dimension `n`; singular matrices are valid | A matrix built from cofactors, with A times its adjugate equal to the determinant times the identity matrix. Returns `Int128[]` in row <<cut 9 chars by kit>>
| `Rank(a, rows, columns)` | `rm_linalgsmall_rank` | Rectangular `a` and its dimensions | How many rows of a matrix are independent of each other. Returns a `long`. An empty matrix has rank 0. |
| `Rref(a, rows, columns)` | `rm_linalgsmall_rref` | Rectangular `a` and its dimensions | The staircase form with exact fractions as a `RowReduction`. `Values` has reduced `Rational` entries in row order. `Rank` is the rank. An empty matrix <<cut 30 chars by kit>>
| `CharacteristicPolynomial(a, n)` | `rm_linalgsmall_characteristic_polynomial` | Square `a`, dimension `n` | Coefficients of det(x I - A), highest power first, as `Int128[]` of length `n + 1`. The empty matrix gives [1]. |

| Visual Basic function | C export | Result |
|---|---|---|
| `Inverse(a, n)` | `rm_python_inverse` | `Rational[]`, n by n. |
| `InverseWithDeterminant(a, n)` | `rm_python_inverse_with_determinant` | The inverse and the determinant. |
| `MatrixPower(a, n, power)` | `rm_python_matrix_power` | `Rational[]`, n by n. |
| `Trace(a, n)` | `rm_python_trace` | `Int128`. |
| `Transpose(a, rows, columns)` | `rm_python_transpose` | `Int128[]`. |
| `Multiply(a, rows, k, b, columns)` | `rm_python_multiply` | `Int128[]`. |
| `Identity(n)` | `rm_python_identity` | `Int128[]`. |
| `IsSymmetric(a, n)` | `rm_python_is_symmetric` | `bool`. |
| `IsPositiveDefiniteExact(a, n)` | `rm_python_is_positive_definite_exact` | `bool`. |
| `Nullspace(a, rows, columns)` | `rm_python_nullspace` | `Counted`: basis rows, nullity. |
| `NullspaceInteger(a, rows, columns)` | `rm_python_nullspace_integer` | `Counted`: whole-number basis rows, nullity. |
| `ColumnSpace(a, rows, columns)` | `rm_python_column_space` | `Counted`: basis vectors, rank. |
| `RowSpace(a, rows, columns)` | `rm_python_row_space` | `Counted`: basis rows, rank. |
| `RankNullity(a, rows, columns)` | `rm_python_rank_nullity` | Rank and nullity. |
| `SolveGeneral(a, rows, columns, b)` | `rm_python_solve_general` | `null` when inconsistent, else the particular solution and the basis. |
| `LeastSquaresExact(a, rows, columns, b)` | `rm_python_least_squares_exact` | `Rational[]`. |
| `ResidualExact(a, rows, columns, b, x)` | `rm_python_residual_exact` | The residual and its squared norm. |
| `ProjectionMatrix(a, rows, columns)` | `rm_python_projection_matrix` | `Rational[]`, rows by rows. |

### `Determinant(a, n)`

**In plain words:** It gives the determinant of a square matrix of whole numbers. You need it to know if a matrix has an inverse and if a linear system has one answer.

**Call:** `LinalgSmall.Determinant(a, n)`

### `Solve(a, n, b)`

**In plain words:** It solves a system of linear equations `A x = b` exactly. You need it when the answers must be exact fractions, not rounded decimals.

**Call:** `LinalgSmall.Solve(a, n, b)`

### `Adjugate(a, n)`

**In plain words:** It gives the adjugate of a square matrix of whole numbers. You need it to write the inverse of a matrix as whole numbers over one determinant.

**Call:** `LinalgSmall.Adjugate(a, n)`

### `Rank(a, rows, columns)`

**In plain words:** It counts the independent rows of a matrix of whole numbers. You need it to know how many of your equations really add information.

**Call:** `LinalgSmall.Rank(a, rows, columns)`

### `Rref(a, rows, columns)`

**In plain words:** It reduces a matrix of whole numbers to its reduced row echelon form, with exact fractions. You need it to see which unknowns are free and what each other unknown depends on.

**Call:** `LinalgSmall.Rref(a, rows, columns)`

### `CharacteristicPolynomial(a, n)`

**In plain words:** It gives the characteristic polynomial of a square matrix of whole numbers. You need it to find the eigenvalues of a matrix.

**Call:** `LinalgSmall.CharacteristicPolynomial(a, n)`

### `Inverse(a, n)`

**In plain words:** The exact inverse of a square matrix, as fractions.

**Call:** `LinalgSmall.Inverse(a, n)`

### `InverseWithDeterminant(a, n)`

**In plain words:** The inverse and the determinant.

**Call:** `LinalgSmall.InverseWithDeterminant(a, n)`

### `MatrixPower(a, n, power)`

**In plain words:** A square matrix to an integer power; a negative power uses the inverse.

**Call:** `LinalgSmall.MatrixPower(a, n, power)`

### `Trace(a, n)`

**In plain words:** The sum of the diagonal.

**Call:** `LinalgSmall.Trace(a, n)`

### `Transpose(a, rows, columns)`

**In plain words:** The transpose.

**Call:** `LinalgSmall.Transpose(a, rows, columns)`

### `Multiply(a, rows, k, b, columns)`

**In plain words:** The product of an `r` by `k` and a `k` by `c` matrix, in `i128`.

**Call:** `LinalgSmall.Multiply(a, rows, k, b, columns)`

### `Identity(n)`

**In plain words:** The identity matrix.

**Call:** `LinalgSmall.Identity(n)`

### `IsSymmetric(a, n)`

**In plain words:** Whether a square matrix equals its transpose.

**Call:** `LinalgSmall.IsSymmetric(a, n)`

### `IsPositiveDefiniteExact(a, n)`

**In plain words:** Whether a matrix is symmetric positive definite, with no tolerance.

**Call:** `LinalgSmall.IsPositiveDefiniteExact(a, n)`

### `Nullspace(a, rows, columns)`

**In plain words:** A basis of the null space, as fractions. Gives the nullity.

**Call:** `LinalgSmall.Nullspace(a, rows, columns)`

### `NullspaceInteger(a, rows, columns)`

**In plain words:** The null space basis with whole numbers.

**Call:** `LinalgSmall.NullspaceInteger(a, rows, columns)`

### `ColumnSpace(a, rows, columns)`

**In plain words:** A basis of the column space: the pivot columns of `a`. Gives the rank.

**Call:** `LinalgSmall.ColumnSpace(a, rows, columns)`

### `RowSpace(a, rows, columns)`

**In plain words:** A basis of the row space: the non-zero rows of the reduced form. Gives the rank.

**Call:** `LinalgSmall.RowSpace(a, rows, columns)`

### `RankNullity(a, rows, columns)`

**In plain words:** The rank and the nullity.

**Call:** `LinalgSmall.RankNullity(a, rows, columns)`

### `SolveGeneral(a, rows, columns, b)`

**In plain words:** The general solution of `A x = b`: a particular solution (free unknowns 0) and a null space basis, or `Inconsistent`.

**Call:** `LinalgSmall.SolveGeneral(a, rows, columns, b)`

### `LeastSquaresExact(a, rows, columns, b)`

**In plain words:** The exact least-squares solution from the normal equations `A'A x = A'b`.

**Call:** `LinalgSmall.LeastSquaresExact(a, rows, columns, b)`

### `ResidualExact(a, rows, columns, b, x)`

**In plain words:** The residual `b - A x` and its squared norm.

**Call:** `LinalgSmall.ResidualExact(a, rows, columns, b, x)`

### `ProjectionMatrix(a, rows, columns)`

**In plain words:** The projection matrix `A (A'A)^-1 A'`.

**Call:** `LinalgSmall.ProjectionMatrix(a, rows, columns)`


## Release notes

Version 0.1.0. This page describes the Visual Basic layer and its functions.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APAC <<cut 20 chars by kit>>

<!-- user-page -->

KIT NOTE, NOT FILE CONTENT: this output was shortened by the kit; the file on disk is whole; show a part with sed -n A,Bp FILE (kit removed 1298 bytes)

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
