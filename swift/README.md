# ricemath-linalg-small for Swift

**Languages:** [Blood](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-linalg-small/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-linalg-small/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-linalg-small/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-linalg-small/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-linalg-small/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-linalg-small/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-linalg-small/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-linalg-small/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-linalg-small/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-linalg-small/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-linalg-small/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-linalg-small/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-linalg-small/blob/main/vb/README.md)

A Swift package over the C library of this project. Find determinants, solve systems,
and reduce matrices with exact fractions. Results do not round. An exact result or inner value
outside the signed 128-bit range gives an error.
The Swift code does no calculation. It calls the C library.

This release is for Swift 6 on Linux. The parts for iPhone and Mac are not in this release.
The package has functions that throw, result structs that are `Sendable`, and an enum for the error kind.
It is not on a package index. Use it from the source download.

## Install

Build from the full source download. Install Swift 6 and Rust first. Run these commands from
the top folder of the download. They need no network.

```sh
cargo build --release --offline --locked -p ricemath-linalg-small-capi
```

Add the package to your own `Package.swift` as a path dependency on the `swift/` folder:

```swift
dependencies: [.package(path: "path/to/download/swift")],
targets: [.executableTarget(name: "App", dependencies: [
    .product(name: "RiceMathLinalgSmall", package: "swift")])]
```

Give the linker the folder of the C library, and the run path:

```sh
swift build -Xlinker -L -Xlinker path/to/download/target/release \
  -Xlinker -rpath -Xlinker path/to/download/target/release
```

The library name is `libricemath_linalg_small_capi.so`.

## Example

The example program is `RiceMathLinalgSmallExample` of the package. This is its complete code:

```swift
import RiceMathLinalgSmall

let det = try LinalgSmall.determinant([3, 8, 4, 6], n: 2)
print(det)
do {
    _ = try LinalgSmall.solve([0], n: 1, b: [1])
} catch let error as LinalgError {
    print("\(error.kind) \(error.argument) \(error.reason)")
}
```

Build and run it from the top folder of the download:

```sh
swift run --package-path swift RiceMathLinalgSmallExample \
  -Xlinker -L -Xlinker "$PWD/target/release" -Xlinker -rpath -Xlinker "$PWD/target/release"
```

Output:

```text
-14
input a the matrix is singular
```

## Errors

Each function that can fail throws a `LinalgError`. It has three fields:

- `kind`: a `LinalgErrorKind`. It is `input` (a value is not valid, for example a singular matrix or a negative size), `length` (an array has the wrong length), `overflow` (a size or an exact result does not fit), `nullPointer` or `internalFault`.
- `argument`: the name of the input that caused the error, for example `a`, `b` or `rows`.
- `reason`: a short text, for example `the matrix is singular`.

Fix: give a matrix and sizes that fit the function. Catch the error with `do { } catch let error as LinalgError { }`.

## Inputs and results

All values have no physical units. Pass matrix entries as a flat `[Int64]` array in row order.
Sizes are nonnegative `Int` values. The array length must equal the product of the sizes.
This library has no standard deviation, no note, no `Double` form, no `Float` form and no uncertain form.
It has no `bulk` call and no `batch` call.

`Integer128` has the unsigned `low` word and the signed `high` word of the C integer.
Read `value` to get an exact `Int128`.
`Rational` has `numerator` and a positive `denominator`, both `Integer128`. Fractions are reduced. Zero is 0/1.
The other results have field names: `Solution` (`numerators`, `denominator`),
`RowReduction` (`values`, `rank`), `Counted` (`values`, `count`),
`InverseWithDeterminant` (`inverse`, `determinant`), `RankNullity` (`rank`, `nullity`),
`GeneralSolution` (`particular`, `basis`) and `Residual` (`residual`, `squaredNorm`).
All of these types are `Sendable`, and the functions can run on many threads at the same time.

## Functions

Call each function as `LinalgSmall.name(...)`. The C names have the prefix `rm_linalgsmall_` or `rm_python_`.
All header functions have Swift functions. The file `swift/not-in-this-package.tsv` has no entry.
`solveGeneral` gives `nil` when the system has no solution.

| Swift function | C function | Inputs (no units) | Result (no unit) |
|---|---|---|---|
| `determinant(a, n)` | `rm_linalgsmall_determinant` | Square `a`, size `n` | `Integer128`. The empty determinant is 1. |
| `characteristicPolynomial(a, n)` | `rm_linalgsmall_characteristic_polynomial` | Square `a`, size `n` | `[Integer128]` of `n + 1` coefficients of det(x I - A), highest power first. |
| `solve(a, n, b)` | `rm_linalgsmall_solve` | Square `a`, size `n`, right side `b` of length `n` | `Solution`: `numerators` and one positive common `denominator`. |
| `adjugate(a, n)` | `rm_linalgsmall_adjugate` | Square `a`, size `n`; a singular matrix is valid | `[Integer128]` in row order. |
| `rank(a, rows, columns)` | `rm_linalgsmall_rank` | Rectangular `a`, `rows`, `columns` | An `Int`. An empty matrix has rank 0. |
| `rref(a, rows, columns)` | `rm_linalgsmall_rref` | Rectangular `a`, `rows`, `columns` | `RowReduction`: `values` (`[Rational]` in row order) and `rank`. |
| `inverse(a, n)` | `rm_python_inverse` | Square `a`, size `n` | `[Rational]` in row order. |
| `inverseWithDeterminant(a, n)` | `rm_python_inverse_with_determinant` | Square `a`, size `n` | `InverseWithDeterminant`: `inverse` and `determinant`. |
| `matrixPower(a, n, power)` | `rm_python_matrix_power` | Square `a`, size `n`, whole `power` (default 2; a negative power uses the inverse) | `[Rational]` in row order. |
| `trace(a, n)` | `rm_python_trace` | Square `a`, size `n` | An `Integer128`. |
| `transpose(a, rows, columns)` | `rm_python_transpose` | Rectangular `a`, `rows`, `columns` | `[Integer128]` with `columns` rows, in row order. |
| `multiply(a, rows, k, b, columns)` | `rm_python_multiply` | `a` of `rows` by `k`, `b` of `k` by `columns` | `[Integer128]` of `rows` by `columns`, in row order. |
| `identity(n)` | `rm_python_identity` | Size `n` | `[Integer128]` of `n` by `n`, in row order. |
| `isSymmetric(a, n)` | `rm_python_is_symmetric` | Square `a`, size `n` | A `Bool`. |
| `isPositiveDefiniteExact(a, n)` | `rm_python_is_positive_definite_exact` | Square `a`, size `n`; the matrix is symmetric | A `Bool`. |
| `nullspace(a, rows, columns)` | `rm_python_nullspace` | Rectangular `a`, `rows`, `columns` | `Counted`: `values` (`[Rational]`, `count` vectors of `columns` entries) and `count`. |
| `nullspaceInteger(a, rows, columns)` | `rm_python_nullspace_integer` | Rectangular `a`, `rows`, `columns` | `Counted` with whole-number vectors. |
| `columnSpace(a, rows, columns)` | `rm_python_column_space` | Rectangular `a`, `rows`, `columns` | `Counted`: `count` basis vectors. |
| `rowSpace(a, rows, columns)` | `rm_python_row_space` | Rectangular `a`, `rows`, `columns` | `Counted`: `count` basis vectors. |
| `rankNullity(a, rows, columns)` | `rm_python_rank_nullity` | Rectangular `a`, `rows`, `columns` | `RankNullity`: `rank` and `nullity`. |
| `solveGeneral(a, rows, columns, b)` | `rm_python_solve_general` | Rectangular `a`, `rows`, `columns`, right side `b` of length `rows` | `GeneralSolution?`: `particular` and `basis`; `nil` when there is no solution. |
| `leastSquaresExact(a, rows, columns, b)` | `rm_python_least_squares_exact` | Rectangular `a`, `rows`, `columns`, `b` of length `rows` | `[Rational]` of length `columns`. |
| `residualExact(a, rows, columns, b, x)` | `rm_python_residual_exact` | Rectangular `a`, `rows`, `columns`, `b`, and `x` as `[Rational]` | `Residual`: `residual` and `squaredNorm`. |
| `projectionMatrix(a, rows, columns)` | `rm_python_projection_matrix` | Rectangular `a`, `rows`, `columns` | `[Rational]` of `rows` by `rows`, in row order. |

Every function can report invalid input, a wrong length, or overflow. `solve` also reports a singular matrix.

### determinant

**In plain words:** It gives the determinant of a square matrix of whole numbers. You need it to know if a matrix has an inverse and if a linear system has one answer.

**Call:** `determinant(a, n)`

**Inputs:** Square `a`, size `n`. All entries are `Int64` with no unit.

**Result:** `Integer128`. The empty determinant is 1.

### characteristicPolynomial

**In plain words:** It gives the characteristic polynomial of a square matrix of whole numbers. You need it to find the eigenvalues of a matrix.

**Call:** `characteristicPolynomial(a, n)`

**Inputs:** Square `a`, size `n`. All entries are `Int64` with no unit.

**Result:** `[Integer128]` of `n + 1` coefficients of det(x I - A), highest power first.

### solve

**In plain words:** It solves a system of linear equations `A x = b` exactly. You need it when the answers must be exact fractions, not rounded decimals.

**Call:** `solve(a, n, b)`

**Inputs:** Square `a`, size `n`, right side `b` of length `n`. All entries are `Int64` with no unit.

**Result:** `Solution`: `numerators` and one positive common `denominator`.

### adjugate

**In plain words:** It gives the adjugate of a square matrix of whole numbers. You need it to write the inverse of a matrix as whole numbers over one determinant.

**Call:** `adjugate(a, n)`

**Inputs:** Square `a`, size `n`; a singular matrix is valid. All entries are `Int64` with no unit.

**Result:** `[Integer128]` in row order.

### rank

**In plain words:** It counts the independent rows of a matrix of whole numbers. You need it to know how many of your equations really add information.

**Call:** `rank(a, rows, columns)`

**Inputs:** Rectangular `a`, `rows`, `columns`. All entries are `Int64` with no unit.

**Result:** An `Int`. An empty matrix has rank 0.

### rref

**In plain words:** It reduces a matrix of whole numbers to its reduced row echelon form, with exact fractions. You need it to see which unknowns are free and what each other unknown depends on.

**Call:** `rref(a, rows, columns)`

**Inputs:** Rectangular `a`, `rows`, `columns`. All entries are `Int64` with no unit.

**Result:** `RowReduction`: `values` (`[Rational]` in row order) and `rank`.

### inverse

**In plain words:** The exact inverse of a square matrix, as fractions.

**Call:** `inverse(a, n)`

**Inputs:** Square `a`, size `n`. All entries are `Int64` with no unit.

**Result:** `[Rational]` in row order.

### inverseWithDeterminant

**In plain words:** The inverse and the determinant.

**Call:** `inverseWithDeterminant(a, n)`

**Inputs:** Square `a`, size `n`. All entries are `Int64` with no unit.

**Result:** `InverseWithDeterminant`: `inverse` and `determinant`.

### matrixPower

**In plain words:** A square matrix to an integer power; a negative power uses the inverse.

**Call:** `matrixPower(a, n, power)`

**Inputs:** Square `a`, size `n`, whole `power` (default 2; a negative power uses the inverse). All entries are `Int64` with no unit.

**Result:** `[Rational]` in row order.

### trace

**In plain words:** The sum of the diagonal.

**Call:** `trace(a, n)`

**Inputs:** Square `a`, size `n`. All entries are `Int64` with no unit.

**Result:** An `Integer128`.

### transpose

**In plain words:** The transpose.

**Call:** `transpose(a, rows, columns)`

**Inputs:** Rectangular `a`, `rows`, `columns`. All entries are `Int64` with no unit.

**Result:** `[Integer128]` with `columns` rows, in row order.

### multiply

**In plain words:** The product of an `r` by `k` and a `k` by `c` matrix, in `i128`.

**Call:** `multiply(a, rows, k, b, columns)`

**Inputs:** `a` of `rows` by `k`, `b` of `k` by `columns`. All entries are `Int64` with no unit.

**Result:** `[Integer128]` of `rows` by `columns`, in row order.

### identity

**In plain words:** The identity matrix.

**Call:** `identity(n)`

**Inputs:** Size `n`. All entries are `Int64` with no unit.

**Result:** `[Integer128]` of `n` by `n`, in row order.

### isSymmetric

**In plain words:** Whether a square matrix equals its transpose.

**Call:** `isSymmetric(a, n)`

**Inputs:** Square `a`, size `n`. All entries are `Int64` with no unit.

**Result:** A `Bool`.

### isPositiveDefiniteExact

**In plain words:** Whether a matrix is symmetric positive definite, with no tolerance.

**Call:** `isPositiveDefiniteExact(a, n)`

**Inputs:** Square `a`, size `n`; the matrix is symmetric. All entries are `Int64` with no unit.

**Result:** A `Bool`.

### nullspace

**In plain words:** A basis of the null space, as fractions. Gives the nullity.

**Call:** `nullspace(a, rows, columns)`

**Inputs:** Rectangular `a`, `rows`, `columns`. All entries are `Int64` with no unit.

**Result:** `Counted`: `values` (`[Rational]`, `count` vectors of `columns` entries) and `count`.

### nullspaceInteger

**In plain words:** The null space basis with whole numbers.

**Call:** `nullspaceInteger(a, rows, columns)`

**Inputs:** Rectangular `a`, `rows`, `columns`. All entries are `Int64` with no unit.

**Result:** `Counted` with whole-number vectors.

### columnSpace

**In plain words:** A basis of the column space: the pivot columns of `a`. Gives the rank.

**Call:** `columnSpace(a, rows, columns)`

**Inputs:** Rectangular `a`, `rows`, `columns`. All entries are `Int64` with no unit.

**Result:** `Counted`: `count` basis vectors.

### rowSpace

**In plain words:** A basis of the row space: the non-zero rows of the reduced form. Gives the rank.

**Call:** `rowSpace(a, rows, columns)`

**Inputs:** Rectangular `a`, `rows`, `columns`. All entries are `Int64` with no unit.

**Result:** `Counted`: `count` basis vectors.

### rankNullity

**In plain words:** The rank and the nullity.

**Call:** `rankNullity(a, rows, columns)`

**Inputs:** Rectangular `a`, `rows`, `columns`. All entries are `Int64` with no unit.

**Result:** `RankNullity`: `rank` and `nullity`.

### solveGeneral

**In plain words:** The general solution of `A x = b`: a particular solution (free unknowns 0) and a null space basis, or `Inconsistent`.

**Call:** `solveGeneral(a, rows, columns, b)`

**Inputs:** Rectangular `a`, `rows`, `columns`, right side `b` of length `rows`. All entries are `Int64` with no unit.

**Result:** `GeneralSolution?`: `particular` and `basis`; `nil` when there is no solution.

### leastSquaresExact

**In plain words:** The exact least-squares solution from the normal equations `A'A x = A'b`.

**Call:** `leastSquaresExact(a, rows, columns, b)`

**Inputs:** Rectangular `a`, `rows`, `columns`, `b` of length `rows`. All entries are `Int64` with no unit.

**Result:** `[Rational]` of length `columns`.

### residualExact

**In plain words:** The residual `b - A x` and its squared norm.

**Call:** `residualExact(a, rows, columns, b, x)`

**Inputs:** Rectangular `a`, `rows`, `columns`, `b`, and `x` as `[Rational]`. All entries are `Int64` with no unit.

**Result:** `Residual`: `residual` and `squaredNorm`.

### projectionMatrix

**In plain words:** The projection matrix `A (A'A)^-1 A'`.

**Call:** `projectionMatrix(a, rows, columns)`

**Inputs:** Rectangular `a`, `rows`, `columns`. All entries are `Int64` with no unit.

**Result:** `[Rational]` of `rows` by `rows`, in row order.

## Release notes

First release of the Swift package. It is for Swift 6 on Linux. It is not on a package index.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
