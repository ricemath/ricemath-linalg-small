# Go library

Languages: [Rust](pages/functions.md) | [C](c-api.md) | [Go](go.md) | [JavaScript and TypeScript](../wasm/js/README.md) | [Python](../python/README.md) | [R](../r/README.md) | [Java](../java/README.md) | [C# and .NET](../csharp/README.md)

The Go package `linalgsmall` does exact arithmetic on small tables of whole numbers (matrices). It ports every function of the Rust crate.

## Status

| Part | Content | State |
|---|---|---|
| 1 | Module, errors, fixture reader | done |
| 2 | Replay helper and all 6 functions | done |
| 3 | This document, the example, the README line | done |
| 4 | cgo package | done |

## Use

- Module path: `github.com/ricemath/ricemath-linalg-small/go`. Package: `linalgsmall`.
- Go 1.24 or newer. Standard library only.
- The module is not published. Use it from a clone. Add a `replace` line to your `go.mod`:

```text
replace github.com/ricemath/ricemath-linalg-small/go => ../ricemath-linalg-small/go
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
| `Ratio` | `Ratio` |
| `Error::InvalidInput` | `InvalidInputError`, `ErrInvalidInput` |
| `Error::Length` | `LengthError`, `ErrLength` |
| `Error::Overflow` | `OverflowError`, `ErrOverflow` |
| `Error::Singular` | `SingularError`, `ErrSingular` |
| `Error::Write` | `WriteError`, `ErrWrite` |

## cgo package

The optional package `linalgsmallcgo` calls the Rust code through the C library. Import path: `github.com/ricemath/ricemath-linalg-small/go/cgo`.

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

## Tests

The Go tests replay `tests/fixtures/values.tsv`. The Go steps of `tools/gate.sh` run these commands:

- `gofumpt -l` and `goimports -l` print nothing.
- `go vet ./...` and `staticcheck ./...`.
- `golangci-lint run ./...` with `go/.golangci.yml`.
- `go test -race ./...`.
- Cross builds for linux/arm64, darwin/arm64, windows/amd64 and js/wasm. A `go vet` for big-endian linux/s390x.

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

Footer: https://justanyone.com

<!-- user-page -->
