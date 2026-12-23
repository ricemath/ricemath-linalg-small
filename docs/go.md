# Go library

Languages: [Rust](pages/functions.md) | [C](c-api.md) | [Go](go.md) | [JavaScript and TypeScript](../wasm/js/README.md) | [Python](../python/README.md) | [R](../r/README.md) | [Java](../java/README.md)

The Go package `linalgsmall` does exact arithmetic on small tables of whole numbers (matrices). It ports every function of the Rust crate.

## Status

| Part | Content | State |
|---|---|---|
| 1 | Module, errors, fixture reader | done |
| 2 | Replay helper and all 6 functions | done |
| 3 | This document, the example, the README line | done |
| 4 | cgo package | planned |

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
