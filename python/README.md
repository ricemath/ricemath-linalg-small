# pyrmathlinalgsmall

**Languages:** [Blood](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-linalg-small/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-linalg-small/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-linalg-small/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-linalg-small/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-linalg-small/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-linalg-small/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-linalg-small/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-linalg-small/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-linalg-small/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-linalg-small/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-linalg-small/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-linalg-small/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-linalg-small/blob/main/vb/README.md)

Exact linear algebra for small integer matrices. This package calls the C library
with `ctypes`. A wheel contains the native library. Python 3.10 or later is required.
There are no runtime dependencies.

## Install

Install the release with `pip install pyrmathlinalgsmall==0.1.0`.

If the registry does not have this version, build it from the source:

The release on PyPI can have fewer functions than this page.

### Build from the source

Run these commands from the root of a fresh clone of the repository.
Build a wheel from the full repository on Linux or macOS.
Cargo and its targets must be available.
The build uses no network and needs no Python build packages.
The build step itself compiles the C library from the root, so no file must be copied by hand.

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

## Number types

All 24 functions use whole numbers only as matrix inputs.
Entries are Python `int` values that fit in signed 64 bits.
Dimensions are nonnegative integers, subject to each function's size rules.
The native integer calls preserve every bit, including `2**53 + 1`.
Results are integers or exact `fractions.Fraction` values, as the function requires.

```python
from pyrmathlinalgsmall import determinant, solve

print(determinant([2**53 + 1], n=1))
print(solve([2], n=1, b=[3]))
```

Output:

```text
9007199254740993
[Fraction(3, 2)]
```

No function has an extra f64, f32, uncertain, ratio or integer form.
All form columns in [the number-form list](../docs/number-forms.tsv) contain `-`.
The existing calls already take exact integers. They have no floating-point input.
The existing `nullspace_integer` function is a native operation, not an extra form.
There are no extra-form examples because those forms do not exist.

Matrix entries cannot be `float`, `numpy.float32`, `Fraction` or `bool` values.
Mixed integer and float inputs are also refused. No input is rounded to an integer.
NumPy is not required or imported by the package.
An integer outside signed 64 bits raises `LinalgOverflowError`.
A `Fraction` with denominator zero raises `ZeroDivisionError` when it is made,
before a library call can receive it.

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
| `inverse` | See [inverse](#inverse). The exact inverse of a square matrix, as fractions. |
| `inverse_with_determinant` | See [inverse_with_determinant](#inverse_with_determinant). The inverse and the determinant. |
| `matrix_power` | See [matrix_power](#matrix_power). A square matrix to an integer power; a negative power uses the inverse. |
| `trace` | See [trace](#trace). The sum of the diagonal. |
| `transpose` | See [transpose](#transpose). The transpose. |
| `multiply` | See [multiply](#multiply). The product of an `r` by `k` and a `k` by `c` matrix, in `i128`. |
| `identity` | See [identity](#identity). The identity matrix. |
| `is_symmetric` | See [is_symmetric](#is_symmetric). Whether a square matrix equals its transpose. |
| `is_positive_definite_exact` | See [is_positive_definite_exact](#is_positive_definite_exact). Whether a matrix is symmetric positive definite, with no tolerance. |
| `nullspace` | See [nullspace](#nullspace). A basis of the null space, as fractions. Gives the nullity. |
| `nullspace_integer` | See [nullspace_integer](#nullspace_integer). The null space basis with whole numbers. |
| `column_space` | See [column_space](#column_space). A basis of the column space: the pivot columns of `a`. Gives the rank. |
| `row_space` | See [row_space](#row_space). A basis of the row space: the non-zero rows of the reduced form. Gives the rank. |
| `rank_nullity` | See [rank_nullity](#rank_nullity). The rank and the nullity. |
| `solve_general` | See [solve_general](#solve_general). The general solution of `A x = b`: a particular solution (free unknowns 0) and a null space basis, or `Inconsistent`. |
| `least_squares_exact` | See [least_squares_exact](#least_squares_exact). The exact least-squares solution from the normal equations `A'A x = A'b`. |
| `residual_exact` | See [residual_exact](#residual_exact). The residual `b - A x` and its squared norm. |
| `projection_matrix` | See [projection_matrix](#projection_matrix). The projection matrix `A (A'A)^-1 A'`. |

`Fraction` is `fractions.Fraction`. Its denominator is positive.
Empty results are empty lists, except the empty polynomial, which is `[1]`.
Each function has type hints and a tested docstring example.
The Rust crate has no `next_...` functions.

### determinant

**In plain words:** It gives the determinant of a square matrix of whole numbers. You need it to know if a matrix has an inverse and if a linear system has one answer.

**Call:** `determinant(a: Sequence[int], n: int) -> int`

**Inputs:** `a`: a flat list of `n * n` entries in row order; each entry fits in signed 64 bits. `n`: the size. No unit.

**Result:** An `int`. The empty determinant is 1.

**It fails when:** A wrong length or an overflow. The call raises `LinalgError`.

### characteristic_polynomial

**In plain words:** It gives the characteristic polynomial of a square matrix of whole numbers. You need it to find the eigenvalues of a matrix.

**Call:** `characteristic_polynomial(a: Sequence[int], n: int) -> list[int]`

**Inputs:** `a`: a flat list of `n * n` entries in row order; each entry fits in signed 64 bits. `n`: the size. No unit.

**Result:** A list of `n + 1` `int` coefficients of `det(x*I-a)`, highest power first. The empty polynomial is `[1]`.

**It fails when:** A wrong length or an overflow. The call raises `LinalgError`.

### solve

**In plain words:** It solves a system of linear equations `A x = b` exactly. You need it when the answers must be exact fractions, not rounded decimals.

**Call:** `solve(a: Sequence[int], n: int, b: Sequence[int]) -> list[Fraction]`

**Inputs:** `a`: a flat list of `n * n` entries in row order; each entry fits in signed 64 bits. `n`: the size. No unit. `b`: `n` entries that fit in signed 64 bits.

**Result:** A list of `n` `Fraction` values.

**It fails when:** A singular matrix, a wrong length or an overflow. The call raises `LinalgError`.

### adjugate

**In plain words:** It gives the adjugate of a square matrix of whole numbers. You need it to write the inverse of a matrix as whole numbers over one determinant.

**Call:** `adjugate(a: Sequence[int], n: int) -> list[int]`

**Inputs:** `a`: a flat list of `n * n` entries in row order; each entry fits in signed 64 bits. `n`: the size. No unit.

**Result:** A list of `n * n` `int` values, in row order. A singular matrix is allowed.

**It fails when:** A wrong length or an overflow. The call raises `LinalgError`.

### rank

**In plain words:** It counts the independent rows of a matrix of whole numbers. You need it to know how many of your equations really add information.

**Call:** `rank(a: Sequence[int], rows: int, columns: int) -> int`

**Inputs:** `a`: a flat list of `rows * columns` entries in row order; each entry fits in signed 64 bits. `rows` and `columns`: the shape. No unit.

**Result:** An `int`. An empty matrix has rank 0.

**It fails when:** A wrong length or an overflow. The call raises `LinalgError`.

### rref

**In plain words:** It reduces a matrix of whole numbers to its reduced row echelon form, with exact fractions. You need it to see which unknowns are free and what each other unknown depends on.

**Call:** `rref(a: Sequence[int], rows: int, columns: int) -> list[Fraction]`

**Inputs:** `a`: a flat list of `rows * columns` entries in row order; each entry fits in signed 64 bits. `rows` and `columns`: the shape. No unit.

**Result:** A list of `rows * columns` `Fraction` values in row order.

**It fails when:** A wrong length or an overflow. The call raises `LinalgError`.

### Exact inverse, spaces and least squares

The functions below take the same kinds of input as the six above. Each one has a section, in the order of the [Rust page](../docs/pages/functions.md).

### inverse

**In plain words:** The exact inverse of a square matrix, as fractions.

**Call:** `inverse(a: Sequence[int], n: int) -> list[Fraction]`

**Inputs:** `a`: a flat list of `n * n` entries in row order; each entry fits in signed 64 bits. `n`: the size, above 0. No unit.

**Result:** A list of `n * n` `Fraction` values, in row order.

**It fails when:** A singular matrix, `n = 0`, a wrong length or an overflow. The call raises `LinalgError` (`LinalgOverflowError` on overflow).

### inverse_with_determinant

**In plain words:** The inverse and the determinant.

**Call:** `inverse_with_determinant(a: Sequence[int], n: int, det_work: list[int] | None = None) -> tuple[list[Fraction], int]`

**Inputs:** `a` and `n`: as for `inverse`. `det_work`: accepted and ignored.

**Result:** A tuple: the inverse as a list of `Fraction` values, and the determinant as an `int`.

**It fails when:** The errors of `inverse`. The call raises `LinalgError` (`LinalgOverflowError` on overflow).

### matrix_power

**In plain words:** A square matrix to an integer power; a negative power uses the inverse.

**Call:** `matrix_power(a: Sequence[int], n: int, power: int) -> list[Fraction]`

**Inputs:** `a` and `n`: as for `inverse`. `power`: a signed 64-bit integer, no unit. A negative power uses the inverse.

**Result:** A list of `n * n` `Fraction` values.

**It fails when:** A singular matrix with a negative power, `n = 0`, a wrong length or an overflow. The call raises `LinalgError` (`LinalgOverflowError` on overflow).

**Example:**

```python
from pyrmathlinalgsmall import inverse, inverse_with_determinant, matrix_power

print(inverse([2, 1, 5, 3], n=2))
print(inverse_with_determinant([2, 1, 5, 3], n=2)[1])
print(matrix_power([1, 1, 1, 0], n=2, power=10))
```

Output:

```text
[Fraction(3, 1), Fraction(-1, 1), Fraction(-5, 1), Fraction(2, 1)]
1
[Fraction(89, 1), Fraction(55, 1), Fraction(55, 1), Fraction(34, 1)]
```

### trace

**In plain words:** The sum of the diagonal.

**Call:** `trace(a: Sequence[int], n: int) -> int`

**Inputs:** `a`: a flat list of `n * n` entries in row order; each entry fits in signed 64 bits. `n`: the size. No unit.

**Result:** An `int`: the sum of the diagonal.

**It fails when:** A wrong length or an overflow. The call raises `LinalgError` (`LinalgOverflowError` on overflow).

### transpose

**In plain words:** The transpose.

**Call:** `transpose(a: Sequence[int], rows: int, columns: int) -> list[int]`

**Inputs:** `a`: a flat list of `rows * columns` entries in row order; each entry fits in signed 64 bits. `rows` and `columns`: the shape. No unit.

**Result:** A list of `int` with `columns` rows and `rows` columns, in row order.

**It fails when:** A wrong length. The call raises `LinalgError` (`LinalgOverflowError` on overflow).

### multiply

**In plain words:** The product of an `r` by `k` and a `k` by `c` matrix, in `i128`.

**Call:** `multiply(a: Sequence[Sequence[int]], b: Sequence[Sequence[int]]) -> list[int]`

**Inputs:** Python: `a` and `b` are lists of rows; `a` is `r` by `k` and `b` is `k` by `c`. JavaScript: `a` and `b` are flat lists in row order; `rows` is `r` and `k` is the inner size; `c` comes from the length of `b`. No unit.

**Result:** A flat list of `r * c` `int` values, in row order.

**It fails when:** Ragged rows, inner sizes that differ, a wrong length or an overflow. The call raises `LinalgError` (`LinalgOverflowError` on overflow).

### identity

**In plain words:** The identity matrix.

**Call:** `identity(n: int) -> list[int]`

**Inputs:** `n`: the size, above 0. No unit.

**Result:** A list of `n * n` `int` values: 1 on the diagonal, 0 elsewhere.

**It fails when:** `n = 0` is an error. The call raises `LinalgError` (`LinalgOverflowError` on overflow).

### is_symmetric

**In plain words:** Whether a square matrix equals its transpose.

**Call:** `is_symmetric(a: Sequence[int], n: int) -> bool`

**Inputs:** `a`: a flat list of `n * n` entries in row order; each entry fits in signed 64 bits. `n`: the size. No unit.

**Result:** A `bool`.

**It fails when:** A wrong length. The call raises `LinalgError` (`LinalgOverflowError` on overflow).

### is_positive_definite_exact

**In plain words:** Whether a matrix is symmetric positive definite, with no tolerance.

**Call:** `is_positive_definite_exact(a: Sequence[int], n: int) -> bool`

**Inputs:** `a`: a flat list of `n * n` entries in row order; each entry fits in signed 64 bits. `n`: the size. No unit. There is no tolerance.

**Result:** A `bool`: true when the matrix is symmetric and positive definite.

**It fails when:** A wrong length or an overflow. The call raises `LinalgError` (`LinalgOverflowError` on overflow).

**Example:**

```python
from pyrmathlinalgsmall import identity, is_positive_definite_exact, is_symmetric, multiply, trace, transpose

print(trace([1, 2, 3, 4], n=2))
print(transpose([1, 2, 3, 4, 5, 6], rows=2, columns=3))
print(multiply([[1, 2], [3, 4]], [[5], [6]]))
print(identity(2))
print(is_symmetric([1, 2, 2, 1], n=2))
print(is_positive_definite_exact([2, -1, -1, 2], n=2))
```

Output:

```text
5
[1, 4, 2, 5, 3, 6]
[17, 39]
[1, 0, 0, 1]
True
True
```

### nullspace

**In plain words:** A basis of the null space, as fractions. Gives the nullity.

**Call:** `nullspace(a: Sequence[int], rows: int, columns: int) -> list[list[Fraction]]`

**Inputs:** `a`: a flat list of `rows * columns` entries in row order; each entry fits in signed 64 bits. `rows` and `columns`: the shape. No unit.

**Result:** A list with one vector of `columns` `Fraction` values for each free column. The length is the nullity.

**It fails when:** A wrong length or an overflow. The call raises `LinalgError` (`LinalgOverflowError` on overflow).

### nullspace_integer

**In plain words:** The null space basis with whole numbers.

**Call:** `nullspace_integer(a: Sequence[int], rows: int, columns: int) -> list[list[int]]`

**Inputs:** As for `nullspace`.

**Result:** A list of vectors of `int`, in lowest terms.

**It fails when:** A wrong length or an overflow. The call raises `LinalgError` (`LinalgOverflowError` on overflow).

### column_space

**In plain words:** A basis of the column space: the pivot columns of `a`. Gives the rank.

**Call:** `column_space(a: Sequence[int], rows: int, columns: int) -> list[list[int]]`

**Inputs:** As for `nullspace`.

**Result:** A list of the pivot columns of `a`, each a list of `rows` `int` values. The length is the rank.

**It fails when:** A wrong length or an overflow. The call raises `LinalgError` (`LinalgOverflowError` on overflow).

### row_space

**In plain words:** A basis of the row space: the non-zero rows of the reduced form. Gives the rank.

**Call:** `row_space(a: Sequence[int], rows: int, columns: int) -> list[list[Fraction]]`

**Inputs:** As for `nullspace`.

**Result:** A list of the non-zero rows of the reduced row echelon form, each a list of `columns` `Fraction` values.

**It fails when:** A wrong length or an overflow. The call raises `LinalgError` (`LinalgOverflowError` on overflow).

### rank_nullity

**In plain words:** The rank and the nullity.

**Call:** `rank_nullity(a: Sequence[int], rows: int, columns: int) -> tuple[int, int]`

**Inputs:** As for `nullspace`.

**Result:** A tuple `(rank, nullity)` of `int`.

**It fails when:** A wrong length or an overflow. The call raises `LinalgError` (`LinalgOverflowError` on overflow).

**Example:**

```python
from pyrmathlinalgsmall import column_space, nullspace, nullspace_integer, rank_nullity, row_space

print(nullspace([1, 2, 3, 2, 4, 6], rows=2, columns=3)[0])
print(nullspace_integer([2, 4, 1, 2], rows=2, columns=2))
print(column_space([1, 2, 3, 2, 4, 6], rows=2, columns=3))
print(row_space([2, 4, 6, 1, 2, 3], rows=2, columns=3)[0][0])
print(rank_nullity([1, 2, 3, 2, 4, 6], rows=2, columns=3))
```

Output:

```text
[Fraction(-2, 1), Fraction(1, 1), Fraction(0, 1)]
[[-2, 1]]
[[1, 2]]
1
(1, 2)
```

### solve_general

**In plain words:** The general solution of `A x = b`: a particular solution (free unknowns 0) and a null space basis, or `Inconsistent`.

**Call:** `solve_general(a: Sequence[int], rows: int, columns: int, b: Sequence[int], particular: list[Fraction] | None = None) -> tuple[list[Fraction], list[list[Fraction]]] | None`

**Inputs:** As for `nullspace`, and `b`: `rows` entries that fit in signed 64 bits. Python: `particular` is an optional list that the call replaces with the particular solution.

**Result:** A tuple of the particular solution (free unknowns are 0) and a null space basis. The result is `None` when the system has no solution.

**It fails when:** A wrong length or an overflow. An inconsistent system is not an error. The call raises `LinalgError` (`LinalgOverflowError` on overflow).

### least_squares_exact

**In plain words:** The exact least-squares solution from the normal equations `A'A x = A'b`.

**Call:** `least_squares_exact(a: Sequence[int], rows: int, columns: int, b: Sequence[int], gram: list[int] | None = None) -> list[Fraction]`

**Inputs:** As for `solve_general`. `gram`: accepted and ignored.

**Result:** A list of `columns` `Fraction` values.

**It fails when:** The columns of `a` depend on each other (kind `RankDeficient` in JavaScript), a wrong length or an overflow. The call raises `LinalgError` (`LinalgOverflowError` on overflow).

### residual_exact

**In plain words:** The residual `b - A x` and its squared norm.

**Call:** `residual_exact(a: Sequence[int], rows: int, columns: int, b: Sequence[int], x: Sequence[Fraction]) -> tuple[list[Fraction], Fraction]`

**Inputs:** As for `solve_general`, and `x`: `columns` exact fractions. JavaScript: each is `{ numerator, denominator }`.

**Result:** A tuple of `b - a*x` and its squared norm, as `Fraction` values.

**It fails when:** A wrong length or an overflow. The call raises `LinalgError` (`LinalgOverflowError` on overflow).

### projection_matrix

**In plain words:** The projection matrix `A (A'A)^-1 A'`.

**Call:** `projection_matrix(a: Sequence[int], rows: int, columns: int, gram: list[int] | None = None) -> list[Fraction]`

**Inputs:** As for `nullspace`. `gram`: accepted and ignored.

**Result:** A list of `rows * rows` `Fraction` values, in row order.

**It fails when:** The columns of `a` depend on each other (kind `RankDeficient` in JavaScript), a wrong length or an overflow. The call raises `LinalgError` (`LinalgOverflowError` on overflow).

**Example:**

```python
from fractions import Fraction

from pyrmathlinalgsmall import least_squares_exact, projection_matrix, residual_exact, solve_general

print(solve_general([1, 2, 3, 2, 4, 6], rows=2, columns=3, b=[6, 12])[0][0])
print(solve_general([1, 2, 3, 2, 4, 6], rows=2, columns=3, b=[6, 13]))
x = least_squares_exact([1, 0, 1, 1, 1, 2], rows=3, columns=2, b=[1, 2, 4])
print(x)
print(residual_exact([1, 0, 1, 1, 1, 2], 3, 2, [1, 2, 4], x)[1])
print(projection_matrix([1, 1], rows=2, columns=1))
```

Output:

```text
6
None
[Fraction(5, 6), Fraction(3, 2)]
1/6
[Fraction(1, 2), Fraction(1, 2), Fraction(1, 2), Fraction(1, 2)]
```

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

## Release notes

The [change log](https://github.com/ricemath/ricemath-linalg-small/blob/main/CHANGELOG.md) lists what is new in each version.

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
