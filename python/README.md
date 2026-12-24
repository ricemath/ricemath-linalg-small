# pyrmathlinalgsmall

Languages: [Rust](../docs/pages/functions.md) | [C](../docs/c-api.md) | [JavaScript and TypeScript](../wasm/js/README.md) | [Python](README.md) | [R](../r/README.md) | [Java](../java/README.md) | [C# and .NET](../csharp/README.md) | [COBOL](../cobol/README.md)

Exact linear algebra for small integer matrices. This package calls the C library
with `ctypes`. A wheel contains the native library. Python 3.10 or later is required.
There are no runtime dependencies. Nothing is published.

## Install

Build a wheel from the full repository on Linux or macOS.
Cargo and its targets must be available.
The build uses no network and needs no Python build packages.

```sh
python3 python/build_backend.py target/python-wheel
python3 -m pip install --no-index target/python-wheel/pyrmathlinalgsmall-*.whl
```

Use a wheel built for your operating system and architecture. The wheel uses the
Python 3 ABI through `ctypes`; it has no CPython extension. Source builds through
PEP 517 must use the full repository: `pip wheel --no-deps --no-build-isolation ./python`.
A standalone source archive is not supplied.

## Example

```python
from pyrmathlinalgsmall import determinant

print(determinant([3, 8, 4, 6], n=2))
```

Output:

```text
-14
```

## Functions

All inputs are dimensionless integers. Entries must fit in signed 64 bits.
Matrices are flat sequences in row order. Dimensions count rows and columns.
Results and exact intermediate values must fit in signed 128 bits.
The package owns all scratch and output buffers. Calls can run from four threads.

| Function | Result |
|---|---|
| `determinant(a, n)` | `int`: the determinant of the `n` by `n` matrix. The empty determinant is 1. |
| `solve(a, n, b)` | `list[Fraction]`: the exact solution of `a*x=b`. A singular matrix is an error. |
| `adjugate(a, n)` | `list[int]`: the adjugate in row order. Singular matrices are valid. |
| `characteristic_polynomial(a, n)` | `list[int]`: coefficients of `det(x*I-a)`, highest power first. |
| `rank(a, rows, columns)` | `int`: the rank over the rationals. Empty matrices have rank zero. |
| `rref(a, rows, columns)` | `list[Fraction]`: the reduced row echelon form, in row order. |

`Fraction` is `fractions.Fraction`. Its denominator is positive.
Empty results are empty lists, except the empty polynomial, which is `[1]`.
Each function has type hints and a tested docstring example.
The Rust crate has no `next_...` functions.

## Errors

Catch `LinalgError`, which is a `ValueError`. Its fields are `kind`, `name`, and
`reason`. `LinalgOverflowError` is also an `OverflowError` and a `LinalgError`.
An overflow names the function or the input that cannot fit.
Kinds are `input`, `length`, `overflow`, `null`, and `internal`.
The last two report C boundary faults.

```python
from pyrmathlinalgsmall import LinalgError, determinant

try:
    determinant([], n=1)
except LinalgError as error:
    print(error.kind, error.name, error.reason)
```

Output:

```text
length a wrong length
```

## Licence

MIT OR Apache-2.0. Both licence texts are included in the wheel.
