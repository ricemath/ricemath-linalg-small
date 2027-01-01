# Go library

**Languages:** [Blood](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-linalg-small/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-linalg-small/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-linalg-small/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-linalg-small/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-linalg-small/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-linalg-small/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-linalg-small/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-linalg-small/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-linalg-small/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-linalg-small/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-linalg-small/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-linalg-small/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-linalg-small/blob/main/vb/README.md)

The Go package `linalgsmall` does exact arithmetic on small tables of whole numbers (matrices). It ports every function of the Rust crate.

## Install

Install version `v0.1.0` with `go get ricemath.com/linalg-small@v0.1.0`.

If the registry does not have this version, build it from the source:

## Use

- Module path: `ricemath.com/linalg-small`. Package: `linalgsmall`.
- Go 1.24 or newer. Standard library only.
- Use it from a clone. Add a `replace` line to your `go.mod`:

```text
replace ricemath.com/linalg-small => ../ricemath-linalg-small/go
```

## API

All matrices are `[]int64` in row order. There are no physical units.

| Rust | Go |
|---|---|
| `determinant` | `Determinant` |
| `solve` | `Solve` |
| `adjugate` | `Adjugate` |
| `rank` | `Rank` |
| `rref` | `Rref` |
| `characteristic_polynomial` | `CharacteristicPolynomial` |
| `inverse` | `Inverse` |
| `inverse_with_determinant` | `InverseWithDeterminant` |
| `matrix_power` | `MatrixPower` |
| `trace` | `Trace` |
| `transpose` | `Transpose` |
| `multiply` | `Multiply` |
| `identity` | `Identity` |
| `is_symmetric` | `IsSymmetric` |
| `is_positive_definite_exact` | `IsPositiveDefiniteExact` |
| `nullspace` | `Nullspace` |
| `nullspace_integer` | `NullspaceInteger` |
| `column_space` | `ColumnSpace` |
| `row_space` | `RowSpace` |
| `rank_nullity` | `RankNullity` |
| `solve_general` | `SolveGeneral` |
| `least_squares_exact` | `LeastSquaresExact` |
| `residual_exact` | `ResidualExact` |
| `projection_matrix` | `ProjectionMatrix` |
| `Ratio` | `Ratio` |
| `Error::RankDeficient` | `RankDeficientError`, `ErrRankDeficient` |
| `Error::InvalidInput` | `InvalidInputError`, `ErrInvalidInput` |
| `Error::Length` | `LengthError`, `ErrLength` |
| `Error::Overflow` | `OverflowError`, `ErrOverflow` |
| `Error::Singular` | `SingularError`, `ErrSingular` |
| `Error::Write` | `WriteError`, `ErrWrite` |

## Inverse, null space and exact least squares

These 18 functions are in package `linalgsmall` only, not in the cgo package. They take the matrix as `[]int64` in row order and write fractions to a `[]Ratio` that you give. They allocate their own work memory, so they have no `work` argum <<cut 109 chars by kit>>

- `Inverse(a, n, out)` writes the exact inverse. `InverseWithDeterminant` also gives the determinant. `MatrixPower` gives `A` to an integer power; a negative power uses the inverse.
- `Trace`, `Transpose`, `Multiply`, `Identity` and `IsSymmetric` are plain helpers.
- `IsPositiveDefiniteExact` tests a symmetric matrix by exact elimination.
- `Nullspace` and `NullspaceInteger` write a null space basis and give the number of vectors. `ColumnSpace` and `RowSpace` write a basis and give the rank. `RankNullity` gives the rank and the nullity.
- `SolveGeneral(a, rows, columns, b, particular, out)` gives a particular solution and a null space basis. `GeneralSolution.Consistent` is false when there is no solution.
- `LeastSquaresExact`, `ResidualExact` and `ProjectionMatrix` do exact least squares. They need full column rank.

Errors: `InvalidInputError` for an empty matrix, `LengthError` for a wrong slice length, `SingularError` for the inverse of a singular matrix, `RankDeficientError` when the columns depend on each other, and `OverflowError` when a value does <<cut 74 chars by kit>>

```go
out := make([]linalgsmall.Ratio, 4)
err := linalgsmall.Inverse([]int64{1, 2, 3, 4}, 2, out)
fmt.Println(err, out[0].Numerator, out[2].Numerator, out[2].Denominator)
```

Output (checked by `ExampleInverse`):

```text
<nil> -2 3 2
```

## cgo package

The optional package `linalgsmallcgo` calls the Rust code through the C library. Import path: `ricemath.com/linalg-small/cgo`.

Build the static library first, from the repository root:

```sh
cargo build --release -p ricemath-linalg-small-capi
```

Then build and test with cgo on: `cd go && go test ./cgo/`. It needs `cc`. With `CGO_ENABLED=0` only the package comment is built.

It gives the exact Rust results through the C library. The 6 functions have the names, the signatures and the errors of package `linalgsmall`. The tests run every fixture row with both packages and check that the results are equal.

Results of one run of `go test -bench . ./cgo/` (Intel Xeon E5-2699 v4):

| Benchmark | ns/op |
|---|---|
| `BenchmarkDeterminantGo` | 286 |
| `BenchmarkDeterminantCgo` | 1096 |
| `BenchmarkRankGo` | 70 |
| `BenchmarkRankCgo` | 1262 |

Which package to choose: use the pure Go package `linalgsmall` by default. It is faster for small matrices, because each cgo call has a fixed cost. Use `linalgsmallcgo` only when you need the results of the Rust code itself.

## Errors

Each error is a pointer to a type. Use `errors.Is` with a sentinel to find the kind. Use `errors.As` with the type to read its fields.

| Sentinel | Type | Text (same as the Rust `Display`) |
|---|---|---|
| `ErrInvalidInput` | `*InvalidInputError` | `name: reason` |
| `ErrLength` | `*LengthError` | `name: length found, expected expected` |
| `ErrOverflow` | `*OverflowError` | `function: the value does not fit` |
| `ErrSingular` | `*SingularError` | `a: the matrix is singular` |
| `ErrWrite` | `*WriteError` | `the writer reported an error` |

## Results

The Go functions take the steps of the Rust code, with the same integer and float types. The Go tests replay the same fixture rows as the Rust tests.

## Example

The code below is checked by `go/docs_test.go`.

```go
work := make([]big.Int, 1)
d, err := linalgsmall.Determinant([]int64{0}, 1, work)
fmt.Printf("determinant=%s err=%v\n", d.Text(10), err)
```

```go
const big62 = int64(4611686018427387904)
a := make([]int64, 36)
for i := range a {
	a[i] = 1
}
for i := 0; i < 6; i++ {
	a[i*7] = big62
}
_, err := linalgsmall.Determinant(a, 6, make([]big.Int, 36))
var oe *linalgsmall.OverflowError
fmt.Printf("is overflow: %v\n", errors.Is(err, linalgsmall.ErrOverflow))
if errors.As(err, &oe) {
	fmt.Printf("function=%s text=%q\n", oe.Function, err.Error())
}
```

<!-- expected output of go/example_test.go -->

```text
determinant=0 err=<nil>
is overflow: true
function=determinant text="determinant: the value does not fit"
```

## Release notes

The [change log](https://github.com/ricemath/ricemath-linalg-small/blob/main/CHANGELOG.md) lists what is new in each version.

## Technical notes

### Tests

The Go tests replay `tests/fixtures/values.tsv`. The Go steps of `tools/gate.sh` run these commands:

- `gofumpt -l` and `goimports -l` print nothing.
- `go vet ./...` and `staticcheck ./...`.
- `golangci-lint run ./...` with `go/.golangci.yml`.
- `go test -race ./...`.
- Cross builds for linux/arm64, darwin/arm64, windows/amd64 and js/wasm. A `go vet` for big-endian linux/s390x.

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

KIT NOTE, NOT FILE CONTENT: this output was shortened by the kit; the file on disk is whole; show a part with sed -n A,Bp FILE (kit removed 1441 bytes)

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
