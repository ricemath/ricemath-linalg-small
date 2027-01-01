# ricemath-linalg-small for C# and .NET

**Languages:** [Blood](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-linalg-small/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-linalg-small/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-linalg-small/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-linalg-small/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-linalg-small/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-linalg-small/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-linalg-small/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-linalg-small/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-linalg-small/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-linalg-small/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-linalg-small/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-linalg-small/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-linalg-small/blob/main/vb/README.md)
[JavaScript and TypeScript](../wasm/js/README.md) | [Python](../python/README.md) |
[R](../r/README.md) | [Java](../java/README.md) | C# and .NET

Exact linear algebra for small integer matrices. Find determinants, solve systems,
and reduce matrices with exact fractions. Results do not round. An exact result
or inner value outside signed 128-bit range gives an error.

Use .NET 10 or later. The assembly `RiceMath.LinalgSmall` calls the C library with
source-generated P/Invoke. It has no third-party package. Use it from C#, F# or
Visual Basic.

## Install

`dotnet add package RiceMath.LinalgSmall --version 0.1.0`

If the registry does not have this version, build it from the source. Install the .NET 10 SDK and Rust first.
Run these commands from the top folder of a copy of this repository. They need no network.

```sh
cargo build --offline --locked --release -p ricemath-linalg-small-capi
mkdir -p target/csharp/nosource
dotnet build csharp/src/RiceMath.LinalgSmall.csproj -c Release -p:RestoreSources="$PWD/target/csharp/nosource"
dotnet add reference target/csharp/bin/RiceMath.LinalgSmall/Release/net10.0/RiceMath.LinalgSmall.dll
```

Run `dotnet add reference` in the folder of your own project. Then set the environment variable
`RICEMATH_LINALG_SMALL_LIB` to the full path of the C library that `cargo build` made. It is in `target/release/`.


The package will carry the C library under `runtimes/<rid>/native/` for these
platforms: linux-x64, linux-arm64, osx-x64, osx-arm64 and win-x64.
The loader finds that file with no setting. The package has no package dependency.
The package is built and tested by `bash csharp/pack.sh`; this library does not upload it.

The assembly needs a native library built for your operating system and architecture.
On Linux its name is `libricemath_linalg_small_capi.so`.
On macOS it is `libricemath_linalg_small_capi.dylib`.
On Windows it is `ricemath_linalg_small_capi.dll`.

The loader tries these sources in order. It continues if a source cannot load.

1. The file named by the environment variable `RICEMATH_LINALG_SMALL_LIB`.
2. The library of the package, at `runtimes/<rid>/native/<file name>` next to the application.
3. The system library search.

If all sources fail, a `DllNotFoundException` names the variable
`RICEMATH_LINALG_SMALL_LIB` and the expected file name.

## Example

This is a complete C# program:

```csharp
using RiceMath.LinalgSmall;

long[] a = [3, 8, 4, 6];
Console.WriteLine(LinalgSmall.Determinant(a, 2));
```

Run it on Linux with the library path in the variable:

```sh
RICEMATH_LINALG_SMALL_LIB="$PWD/target/release/libricemath_linalg_small_capi.so" dotnet run
```

Output:

```text
-14
```

The same call in F#:

```fsharp
open RiceMath.LinalgSmall

let a = [| 3L; 8L; 4L; 6L |]
printfn "%A" (LinalgSmall.Determinant(System.ReadOnlySpan<int64>(a), 2))
```

The same call in Visual Basic:

```vb
Imports RiceMath.LinalgSmall

Module Program
    Sub Main()
        Dim a As Long() = {3, 8, 4, 6}
        Console.WriteLine(LinalgSmall.Determinant(a, 2))
    End Sub
End Module
```

Both print `-14`.

## Inputs and results

All values have no physical units. Pass matrix entries as a `ReadOnlySpan<long>`
in row order. An array converts to a span. Each entry is a signed 64-bit integer.
Dimensions are nonnegative `int` values. The span length must equal the product of
the dimensions. The library works on integers only: it has no `double` or `float` form.

Large results are `System.Int128` values. `Rational` is a `readonly record struct`
with `Numerator` and a positive `Denominator`. Fractions are reduced. Zero is 0/1.
`Solution` and `RowReduction` are `readonly record struct` values too.

Each call copies its inputs to native memory and frees that memory before it
returns. Calls with independent inputs can run on more than one thread.

## Functions

All methods below are static members of `LinalgSmall`. The C names have the
prefix `rm_linalgsmall_`. All six header functions have a method.
The exception list is empty: the header has no callback, no `double` form and no `float` form.

| C# method | C function | Inputs | Result |
|---|---|---|---|
| `Determinant(a, n)` | `rm_linalgsmall_determinant` | Square `a`, dimension `n` | One number that tells how a matrix scales area or volume, and if it has an inverse. Returns `Int128`. The empty determinant is 1. |
| `Solve(a, n, b)` | `rm_linalgsmall_solve` | Square `a`, dimension `n`, right side `b` of length `n` | The answer of `A x = b` as a `Solution`. `Numerators` has `n` integers. `Denominator` is their positive common denominator. Their common <<cut 15 chars by kit>>
| `Adjugate(a, n)` | `rm_linalgsmall_adjugate` | Square `a`, dimension `n`; singular matrices are valid | A matrix built from cofactors, with A times its adjugate equal to the determinant times the identity matrix. Returns `Int128[]` in row <<cut 9 chars by kit>>
| `Rank(a, rows, columns)` | `rm_linalgsmall_rank` | Rectangular `a` and its dimensions | How many rows of a matrix are independent of each other. Returns a `long`. An empty matrix has rank 0. |
| `Rref(a, rows, columns)` | `rm_linalgsmall_rref` | Rectangular `a` and its dimensions | The staircase form with exact fractions as a `RowReduction`. `Values` has reduced `Rational` entries in row order. `Rank` is the rank. An empty matrix <<cut 30 chars by kit>>
| `CharacteristicPolynomial(a, n)` | `rm_linalgsmall_characteristic_polynomial` | Square `a`, dimension `n` | Coefficients of det(x I - A), highest power first, as `Int128[]` of length `n + 1`. The empty matrix gives [1]. |

Every method can report invalid input, a wrong length, or overflow.
`Solve` also reports a singular matrix.

### Inverse, space and least-squares functions

These methods give exact fractions (`Rational`) or whole numbers. Matrices are flat spans in row order. There are no units.
The plain call comes first: `LinalgSmall.Inverse([2, 1, 5, 3], 2)` gives the fractions `3, -1, -5, 2`.
A `Counted` result has the fractions in `Values` and the count (rank, nullity or a flag) in `Count`.
Each method reports invalid input, a wrong length or overflow as a `LinalgException`.
`Inverse`, `InverseWithDeterminant` and a negative `MatrixPower` also report a singular matrix.
`LeastSquaresExact` and `ProjectionMatrix` report a matrix without full column rank.
They call the C exports `rm_python_*`; there is no `float` form, because the Rust crate has none.

| Method | C export | Result |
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

## Errors

Catch `LinalgException`. Its `Kind` is the enum `LinalgErrorKind`. Its `Argument`
and `Reason` keep the fields of the C error detail. The message has all three
fields. A native status code never goes back to the caller as a number.

The kinds are `Input`, `Length`, `Overflow`, `NullPointer` and `Internal`.
A negative dimension and a wrong span length are found in C# with the same fields.
The C library checks the other inputs.

```csharp
using RiceMath.LinalgSmall;

try
{
    LinalgSmall.Solve([0], 1, [1]);
}
catch (LinalgException error)
{
    Console.WriteLine($"{error.Kind} {error.Argument} {error.Reason}");
}
```

Output:

```text
Input a the matrix is singular
```

## Release notes

The first C# version supplies all six C functions, exact result records,
structured errors, and library loading from a variable, a package folder or the system.

## Source and licence

MIT OR Apache-2.0. See [MIT](../LICENSE-MIT) and [Apache-2.0](../LICENSE-APACHE).

[Source](https://github.com/ricemath/ricemath-linalg-small/tree/main/csharp)

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APAC <<cut 20 chars by kit>>

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APAC <<cut 20 chars by kit>>

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APAC <<cut 20 chars by kit>>

<!-- user-page -->

KIT NOTE, NOT FILE CONTENT: this output was shortened by the kit; the file on disk is whole; show a part with sed -n A,Bp FILE (kit removed 1290 bytes)

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
