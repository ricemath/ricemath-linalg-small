# ricemath-linalg-small for PHP

**Languages:** [Blood](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-linalg-small/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-linalg-small/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-linalg-small/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-linalg-small/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-linalg-small/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-linalg-small/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-linalg-small/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-linalg-small/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-linalg-small/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-linalg-small/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-linalg-small/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-linalg-small/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-linalg-small/blob/main/vb/README.md)

Exact linear algebra for small integer matrices. Find determinants, solve systems,
and reduce matrices with exact fractions. Results do not round. An exact result
or inner value outside signed 128-bit range gives an error.

Use PHP 8.2 or later with the `ffi` extension. This package has no other
package as a dependency. It calls the C library `ricemath-linalg-small-capi`.

## Install

Build from the full source download. Install PHP 8.2 or later with `ext-ffi`,
Composer and Rust first. Run these commands from the top folder of the download.
They need no network.

```sh
cargo build --release --offline --locked -p ricemath-linalg-small-capi
mkdir -p /path/to/app/vendor-src
cp -r php /path/to/app/vendor-src/linalg-small
```

Use a Composer path repository. Add this to the `composer.json` of your program:

```json
{
    "repositories": [{"type": "path", "url": "vendor-src/linalg-small"}],
    "require": {"ricemath/linalg-small": "*@dev"}
}
```

Then run `composer update ricemath/linalg-small`. The package is not on
Packagist: use the path repository only. Without Composer, use
`require 'php/src/autoload.php';`.

The package needs the C library built above. The loader tries these places in order.
It continues if a place cannot load.

1. The file named by the environment variable `RICEMATH_LINALG_SMALL_LIB`.
2. The file in the folder `php/lib/` of the package.
3. The system library search, with the file name only.

On Linux the file name is `libricemath_linalg_small_capi.so`. On macOS it is
`libricemath_linalg_small_capi.dylib`. On Windows it is `ricemath_linalg_small_capi.dll`.
If all places fail, `LinalgException` has the kind `ErrorKind::Load`.
Its message names each place that the loader tried.

### The ffi.enable setting

PHP on the command line runs FFI when `ffi.enable` is `1` or `true`.
Its default value is `preload`. With `preload`, a web server (FPM or Apache)
does not allow FFI in a normal request. Use one of these two ways:

- Set `ffi.enable=1` in `php.ini` for the command line only.
- For a web server, keep `ffi.enable=preload`, and list a PHP file in
  `opcache.preload` that loads the package with `RiceMath\LinalgSmall\Native::ffi()`.
  The server then lets requests use the loaded library.

## Example

Save this complete example as `example.php`:

```php
<?php

declare(strict_types=1);

require __DIR__ . '/vendor/autoload.php';

use RiceMath\LinalgSmall\LinalgSmall;

$a = [3, 8, 4, 6];
echo LinalgSmall::determinant($a, 2), "\n";
```

Run it on Linux:

```sh
RICEMATH_LINALG_SMALL_LIB="$PWD/target/release/libricemath_linalg_small_capi.so" \
  php -d ffi.enable=1 example.php
```

Output:

```text
-14
```

## Inputs and results

All values have no physical units. Pass a matrix as a flat `array` of `int`
values in row order. Each entry is a signed 64-bit PHP `int`. Dimensions are
nonnegative `int` values. The array length must equal the product of the dimensions.

`Integer128` is a readonly object with the unsigned `low` word and the signed `high`
word of the C integer. Call `toString()`, or use it as text, to read its exact value.
`Rational` has `numerator` and a positive `denominator`, both `Integer128`.
Fractions are reduced. Zero is 0/1. Use `(string) $rational` to read one as `3/2`, or `3`.

The library has no calls with a standard deviation, a note or a unit, and no `float`
form: all results are exact. Calls with several results return a readonly object
with named fields: `Solution`, `RowReduction`, `Counted`, `InverseWithDeterminant`,
`RankNullity`, `GeneralSolution` and `Residual`.
The package has no `bulk` or `batch` call.

Each call copies its inputs to C memory and frees that memory before it returns.

## Functions

Import `RiceMath\LinalgSmall\LinalgSmall`. All methods are static.
The C names have the prefix `rm_linalgsmall_` or `rm_python_`.
All header functions have PHP methods. The list of exceptions is empty.
Every method can report invalid input, a wrong length, or overflow.

| PHP method | C function | Inputs and units | Result and unit |
|---|---|---|---|
| `determinant(a, n)` | `rm_linalgsmall_determinant` | `a`, `n` (no unit) | an `Integer128`. The empty determinant is 1. (no unit) |
| `characteristicPolynomial(a, n)` | `rm_linalgsmall_characteristic_polynomial` | `a`, `n` (no unit) | a `list` of `Integer128` of `n + 1` coefficients of det(x I - A), highest power first. (no unit) |
| `solve(a, n, b)` | `rm_linalgsmall_solve` | `a`, `n`, `b` (no unit) | The numerators and one positive common denominator. (no unit) |
| `adjugate(a, n)` | `rm_linalgsmall_adjugate` | `a`, `n` (no unit) | a `list` of `Integer128` of the adjugate in row order. A singular matrix is valid. (no unit) |
| `rank(a, rows, columns)` | `rm_linalgsmall_rank` | `a`, `rows`, `columns` (no unit) | The rank, as a number. An empty matrix has rank 0. (no unit) |
| `rref(a, rows, columns)` | `rm_linalgsmall_rref` | `a`, `rows`, `columns` (no unit) | The reduced row echelon form as a `list` of `Rational` in row order, and the rank. (no unit) |
| `inverse(a, n)` | `rm_python_inverse` | `a`, `n` (no unit) | a `list` of `Rational` of the inverse in row order. (no unit) |
| `inverseWithDeterminant(a, n)` | `rm_python_inverse_with_determinant` | `a`, `n` (no unit) | The inverse as a `list` of `Rational`, and the determinant as an `Integer128`. (no unit) |
| `matrixPower(a, n, power)` | `rm_python_matrix_power` | `a`, `n`, `power` (no unit) | a `list` of `Rational` of the matrix to the power, in row order. (no unit) |
| `trace(a, n)` | `rm_python_trace` | `a`, `n` (no unit) | The sum of the diagonal, as an `Integer128`. (no unit) |
| `transpose(a, rows, columns)` | `rm_python_transpose` | `a`, `rows`, `columns` (no unit) | a `list` of `Integer128` of the transpose, with `columns` rows, in row order. (no unit) |
| `multiply(a, rows, k, b, columns)` | `rm_python_multiply` | `a`, `rows`, `k`, `b`, `columns` (no unit) | a `list` of `Integer128` of the product, `rows` by `columns`, in row order. Here `a` has `k` columns. (no unit) |
| `identity(n)` | `rm_python_identity` | `n` (no unit) | a `list` of `Integer128` of the identity matrix in row order. (no unit) |
| `isSymmetric(a, n)` | `rm_python_is_symmetric` | `a`, `n` (no unit) | A `bool`: true when the matrix equals its transpose. (no unit) |
| `isPositiveDefiniteExact(a, n)` | `rm_python_is_positive_definite_exact` | `a`, `n` (no unit) | A `bool`: true when the matrix is symmetric and positive definite. (no unit) |
| `nullspace(a, rows, columns)` | `rm_python_nullspace` | `a`, `rows`, `columns` (no unit) | A basis of the null space as a `list` of `Rational`, one vector of `columns` entries after another, and the nullity. (no unit) |
| `nullspaceInteger(a, rows, columns)` | `rm_python_nullspace_integer` | `a`, `rows`, `columns` (no unit) | A null space basis of whole numbers with no common factor in a vector, and the nullity. (no unit) |
| `columnSpace(a, rows, columns)` | `rm_python_column_space` | `a`, `rows`, `columns` (no unit) | The pivot columns as whole numbers, and the rank. (no unit) |
| `rowSpace(a, rows, columns)` | `rm_python_row_space` | `a`, `rows`, `columns` (no unit) | The nonzero rows of the reduced row echelon form as a `list` of `Rational`, and the rank. (no unit) |
| `rankNullity(a, rows, columns)` | `rm_python_rank_nullity` | `a`, `rows`, `columns` (no unit) | The rank and the nullity. (no unit) |
| `solveGeneral(a, rows, columns, b)` | `rm_python_solve_general` | `a`, `rows`, `columns`, `b` (no unit) | One particular solution and a null space basis as a `list` of `Rational`. There is no result (`null`) when the system has no solution. (no unit) |
| `leastSquaresExact(a, rows, columns, b)` | `rm_python_least_squares_exact` | `a`, `rows`, `columns`, `b` (no unit) | a `list` of `Rational` of the exact least-squares solution, one for each column. (no unit) |
| `residualExact(a, rows, columns, b, x)` | `rm_python_residual_exact` | `a`, `rows`, `columns`, `b`, `x` (no unit) | The residual `b - A x` as a `list` of `Rational`, and its squared length as one fraction. (no unit) |
| `projectionMatrix(a, rows, columns)` | `rm_python_projection_matrix` | `a`, `rows`, `columns` (no unit) | a `list` of `Rational` of the projection onto the column space, `rows` by `rows`, in row order. (no unit) |

### `determinant(a, n)`

**In plain words:** It gives the determinant of a square matrix of whole numbers. You need it to know if a matrix has an inverse and if a linear system has one answer.

**Call:** `determinant(a, n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `array` of `int` | none | The matrix in row order. | Length `n * n`. Each entry is a PHP `int`. |
| `n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** an `Integer128`. The empty determinant is 1.

**Errors:** `ErrorKind::Length` when the array length is not `n * n`. `ErrorKind::Overflow` when a value needs more than 128 bits. Fix: give a matrix and sizes that fit the function.

**Example:**

```php
echo LinalgSmall::determinant([3, 8, 4, 6], 2), "\n";
```

Output: `-14`.

### `characteristicPolynomial(a, n)`

**In plain words:** It gives the characteristic polynomial of a square matrix of whole numbers. You need it to find the eigenvalues of a matrix.

**Call:** `characteristicPolynomial(a, n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `array` of `int` | none | The matrix in row order. | Length `n * n`. Each entry is a PHP `int`. |
| `n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** a `list` of `Integer128` of `n + 1` coefficients of det(x I - A), highest power first.

**Errors:** `ErrorKind::Length` when the array length is not `n * n`. `ErrorKind::Overflow` when a value needs more than 128 bits. Fix: give a matrix and sizes that fit the function.

**Example:**

```php
echo implode(",", LinalgSmall::characteristicPolynomial([2], 1)), "\n";
```

Output: `1,-2`.

### `solve(a, n, b)`

**In plain words:** It solves a system of linear equations `A x = b` exactly. You need it when the answers must be exact fractions, not rounded decimals.

**Call:** `solve(a, n, b)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `array` of `int` | none | The matrix in row order. | Length `n * n`. Each entry is a PHP `int`. |
| `n` | integer | none | Number of rows and columns. | At least 0. |
| `b` | `array` of `int` | none | The right side. | Length `rows`. Each entry is a PHP `int`. |

**Result:** The numerators and one positive common denominator.

**Errors:** `ErrorKind::Length` for a wrong size. `ErrorKind::Input` for a singular matrix. `ErrorKind::Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```php
$s = LinalgSmall::solve([2], 1, [3]);
echo $s->numerators[0], "/", $s->denominator, "\n";
```

Output: `3/2`.

### `adjugate(a, n)`

**In plain words:** It gives the adjugate of a square matrix of whole numbers. You need it to write the inverse of a matrix as whole numbers over one determinant.

**Call:** `adjugate(a, n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `array` of `int` | none | The matrix in row order. | Length `n * n`. Each entry is a PHP `int`. |
| `n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** a `list` of `Integer128` of the adjugate in row order. A singular matrix is valid.

**Errors:** `ErrorKind::Length` when the array length is not `n * n`. `ErrorKind::Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```php
echo implode(",", LinalgSmall::adjugate([1, 2, 3, 4], 2)), "\n";
```

Output: `4,-2,-3,1`.

### `rank(a, rows, columns)`

**In plain words:** It counts the independent rows of a matrix of whole numbers. You need it to know how many of your equations really add information.

**Call:** `rank(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `array` of `int` | none | The matrix in row order. | Length `rows * columns`. Each entry is a PHP `int`. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** The rank, as a number. An empty matrix has rank 0.

**Errors:** `ErrorKind::Length` when the array length is not `rows * columns`. `ErrorKind::Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```php
echo LinalgSmall::rank([1, 2, 2, 4], 2, 2), "\n";
```

Output: `1`.

### `rref(a, rows, columns)`

**In plain words:** It reduces a matrix of whole numbers to its reduced row echelon form, with exact fractions. You need it to see which unknowns are free and what each other unknown depends on.

**Call:** `rref(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `array` of `int` | none | The matrix in row order. | Length `rows * columns`. Each entry is a PHP `int`. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** The reduced row echelon form as a `list` of `Rational` in row order, and the rank.

**Errors:** `ErrorKind::Length` when the array length is not `rows * columns`. `ErrorKind::Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```php
$r = LinalgSmall::rref([2, 4, 1, 3], 2, 2);
echo implode(",", $r->values), " rank ", $r->rank, "\n";
```

Output: `1,0,0,1 rank 2`.

### `inverse(a, n)`

**In plain words:** The exact inverse of a square matrix, as fractions.

**Call:** `inverse(a, n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `array` of `int` | none | The matrix in row order. | Length `n * n`. Each entry is a PHP `int`. |
| `n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** a `list` of `Rational` of the inverse in row order.

**Errors:** `ErrorKind::Length` when the matrix is not square or the length is wrong. `ErrorKind::Input` for a singular matrix. `ErrorKind::Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```php
echo implode(",", LinalgSmall::inverse([2, 1, 5, 3], 2)), "\n";
```

Output: `3,-1,-5,2`.

### `inverseWithDeterminant(a, n)`

**In plain words:** The inverse and the determinant.

**Call:** `inverseWithDeterminant(a, n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `array` of `int` | none | The matrix in row order. | Length `n * n`. Each entry is a PHP `int`. |
| `n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** The inverse as a `list` of `Rational`, and the determinant as an `Integer128`.

**Errors:** As `inverse`. Fix: give a matrix and sizes that fit the function.

**Example:**

```php
$r = LinalgSmall::inverseWithDeterminant([2], 1);
echo implode(",", $r->inverse), " det ", $r->determinant, "\n";
```

Output: `1/2 det 2`.

### `matrixPower(a, n, power)`

**In plain words:** A square matrix to an integer power; a negative power uses the inverse.

**Call:** `matrixPower(a, n, power)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `array` of `int` | none | The matrix in row order. | Length `n * n`. Each entry is a PHP `int`. |
| `n` | integer | none | Number of rows and columns. | At least 0. |
| `power` | integer | none | The power. | A whole number. A negative power uses the inverse. |

**Result:** a `list` of `Rational` of the matrix to the power, in row order.

**Errors:** `ErrorKind::Length` for a wrong size. `ErrorKind::Input` for a negative power of a singular matrix. `ErrorKind::Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```php
echo implode(",", LinalgSmall::matrixPower([1, 1, 0, 1], 2, 2)), "\n";
```

Output: `1,2,0,1`.

### `trace(a, n)`

**In plain words:** The sum of the diagonal.

**Call:** `trace(a, n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `array` of `int` | none | The matrix in row order. | Length `n * n`. Each entry is a PHP `int`. |
| `n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** The sum of the diagonal, as an `Integer128`.

**Errors:** `ErrorKind::Length` when the matrix is not square. `ErrorKind::Overflow` when the sum is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```php
echo LinalgSmall::trace([1, 2, 3, 4], 2), "\n";
```

Output: `5`.

### `transpose(a, rows, columns)`

**In plain words:** The transpose.

**Call:** `transpose(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `array` of `int` | none | The matrix in row order. | Length `rows * columns`. Each entry is a PHP `int`. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** a `list` of `Integer128` of the transpose, with `columns` rows, in row order.

**Errors:** `ErrorKind::Length` when the array length is not `rows * columns`. Fix: give a matrix and sizes that fit the function.

**Example:**

```php
echo implode(",", LinalgSmall::transpose([1, 2, 3, 4, 5, 6], 2, 3)), "\n";
```

Output: `1,4,2,5,3,6`.

### `multiply(a, rows, k, b, columns)`

**In plain words:** The product of an `r` by `k` and a `k` by `c` matrix, in `i128`.

**Call:** `multiply(a, rows, k, b, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `array` of `int` | none | The matrix in row order. | Length `rows * columns`. Each entry is a PHP `int`. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `k` | integer | none | Columns of `a` and rows of `b`. | At least 0. |
| `b` | `array` of `int` | none | The right matrix in row order. | Length `k * columns`. Each entry is a PHP `int`. |
| `columns` | integer | none | Number of columns of `b`. | At least 0. |

**Result:** a `list` of `Integer128` of the product, `rows` by `columns`, in row order. Here `a` has `k` columns.

**Errors:** `ErrorKind::Length` when a size is wrong. `ErrorKind::Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```php
echo implode(",", LinalgSmall::multiply([1, 2], 1, 2, [3, 4], 1)), "\n";
```

Output: `11`.

### `identity(n)`

**In plain words:** The identity matrix.

**Call:** `identity(n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `n` | integer | none | Size of the identity matrix. | At least 0. |

**Result:** a `list` of `Integer128` of the identity matrix in row order.

**Errors:** `ErrorKind::Input` when `n` is negative. Fix: give a matrix and sizes that fit the function.

**Example:**

```php
echo implode(",", LinalgSmall::identity(2)), "\n";
```

Output: `1,0,0,1`.

### `isSymmetric(a, n)`

**In plain words:** Whether a square matrix equals its transpose.

**Call:** `isSymmetric(a, n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `array` of `int` | none | The matrix in row order. | Length `n * n`. Each entry is a PHP `int`. |
| `n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** A `bool`: true when the matrix equals its transpose.

**Errors:** `ErrorKind::Length` when the matrix is not square. Fix: give a matrix and sizes that fit the function.

**Example:**

```php
echo LinalgSmall::isSymmetric([1, 2, 2, 1], 2) ? "true" : "false", "\n";
```

Output: `true`.

### `isPositiveDefiniteExact(a, n)`

**In plain words:** Whether a matrix is symmetric positive definite, with no tolerance.

**Call:** `isPositiveDefiniteExact(a, n)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `array` of `int` | none | The matrix in row order. | Length `n * n`. Each entry is a PHP `int`. |
| `n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** A `bool`: true when the matrix is symmetric and positive definite.

**Errors:** `ErrorKind::Length` when the matrix is not square. `ErrorKind::Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```php
echo LinalgSmall::isPositiveDefiniteExact([2, 0, 0, 2], 2) ? "true" : "false", "\n";
```

Output: `true`.

### `nullspace(a, rows, columns)`

**In plain words:** A basis of the null space, as fractions. Gives the nullity.

**Call:** `nullspace(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `array` of `int` | none | The matrix in row order. | Length `rows * columns`. Each entry is a PHP `int`. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** A basis of the null space as a `list` of `Rational`, one vector of `columns` entries after another, and the nullity.

**Errors:** `ErrorKind::Length` for a wrong size. `ErrorKind::Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```php
$r = LinalgSmall::nullspace([1, 1], 1, 2);
echo implode(",", $r->values), " nullity ", $r->count, "\n";
```

Output: `-1,1 nullity 1`.

### `nullspaceInteger(a, rows, columns)`

**In plain words:** The null space basis with whole numbers.

**Call:** `nullspaceInteger(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `array` of `int` | none | The matrix in row order. | Length `rows * columns`. Each entry is a PHP `int`. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** A null space basis of whole numbers with no common factor in a vector, and the nullity.

**Errors:** `ErrorKind::Length` for a wrong size. `ErrorKind::Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```php
$r = LinalgSmall::nullspaceInteger([1, 1], 1, 2);
echo implode(",", $r->values), " nullity ", $r->count, "\n";
```

Output: `-1,1 nullity 1`.

### `columnSpace(a, rows, columns)`

**In plain words:** A basis of the column space: the pivot columns of `a`. Gives the rank.

**Call:** `columnSpace(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `array` of `int` | none | The matrix in row order. | Length `rows * columns`. Each entry is a PHP `int`. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** The pivot columns as whole numbers, and the rank.

**Errors:** `ErrorKind::Length` for a wrong size. `ErrorKind::Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```php
$r = LinalgSmall::columnSpace([1, 2, 2, 4], 2, 2);
echo implode(",", $r->values), " rank ", $r->count, "\n";
```

Output: `1,2 rank 1`.

### `rowSpace(a, rows, columns)`

**In plain words:** A basis of the row space: the non-zero rows of the reduced form. Gives the rank.

**Call:** `rowSpace(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `array` of `int` | none | The matrix in row order. | Length `rows * columns`. Each entry is a PHP `int`. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** The nonzero rows of the reduced row echelon form as a `list` of `Rational`, and the rank.

**Errors:** `ErrorKind::Length` for a wrong size. `ErrorKind::Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```php
$r = LinalgSmall::rowSpace([1, 2, 2, 4], 2, 2);
echo implode(",", $r->values), " rank ", $r->count, "\n";
```

Output: `1,2 rank 1`.

### `rankNullity(a, rows, columns)`

**In plain words:** The rank and the nullity.

**Call:** `rankNullity(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `array` of `int` | none | The matrix in row order. | Length `rows * columns`. Each entry is a PHP `int`. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** The rank and the nullity.

**Errors:** `ErrorKind::Length` for a wrong size. `ErrorKind::Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```php
$r = LinalgSmall::rankNullity([1, 2, 2, 4], 2, 2);
echo $r->rank, " ", $r->nullity, "\n";
```

Output: `1 1`.

### `solveGeneral(a, rows, columns, b)`

**In plain words:** The general solution of `A x = b`: a particular solution (free unknowns 0) and a null space basis, or `Inconsistent`.

**Call:** `solveGeneral(a, rows, columns, b)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `array` of `int` | none | The matrix in row order. | Length `rows * columns`. Each entry is a PHP `int`. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |
| `b` | `array` of `int` | none | The right side. | Length `rows`. Each entry is a PHP `int`. |

**Result:** One particular solution and a null space basis as a `list` of `Rational`. There is no result (`null`) when the system has no solution.

**Errors:** `ErrorKind::Length` for a wrong size. `ErrorKind::Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```php
$r = LinalgSmall::solveGeneral([2], 1, 1, [3]);
echo implode(",", $r->particular), "\n";
```

Output: `3/2`.

### `leastSquaresExact(a, rows, columns, b)`

**In plain words:** The exact least-squares solution from the normal equations `A'A x = A'b`.

**Call:** `leastSquaresExact(a, rows, columns, b)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `array` of `int` | none | The matrix in row order. | Length `rows * columns`. Each entry is a PHP `int`. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |
| `b` | `array` of `int` | none | The right side. | Length `rows`. Each entry is a PHP `int`. |

**Result:** a `list` of `Rational` of the exact least-squares solution, one for each column.

**Errors:** `ErrorKind::Input` when the matrix has no full column rank. `ErrorKind::Length` for a wrong size. `ErrorKind::Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```php
echo implode(",", LinalgSmall::leastSquaresExact([1, 1], 2, 1, [1, 3])), "\n";
```

Output: `2`.

### `residualExact(a, rows, columns, b, x)`

**In plain words:** The residual `b - A x` and its squared norm.

**Call:** `residualExact(a, rows, columns, b, x)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `array` of `int` | none | The matrix in row order. | Length `rows * columns`. Each entry is a PHP `int`. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |
| `b` | `array` of `int` | none | The right side. | Length `rows`. Each entry is a PHP `int`. |
| `x` | `array` of `int` | none | One fraction for each column. | Length `columns`. |

**Result:** The residual `b - A x` as a `list` of `Rational`, and its squared length as one fraction.

**Errors:** `ErrorKind::Length` for a wrong size. `ErrorKind::Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```php
$x = LinalgSmall::leastSquaresExact([1], 1, 1, [2]);
$r = LinalgSmall::residualExact([1], 1, 1, [3], $x);
echo $r->squaredNorm, "\n";
```

Output: `1`.

### `projectionMatrix(a, rows, columns)`

**In plain words:** The projection matrix `A (A'A)^-1 A'`.

**Call:** `projectionMatrix(a, rows, columns)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | `array` of `int` | none | The matrix in row order. | Length `rows * columns`. Each entry is a PHP `int`. |
| `rows` | integer | none | Number of rows. | At least 0. |
| `columns` | integer | none | Number of columns. | At least 0. |

**Result:** a `list` of `Rational` of the projection onto the column space, `rows` by `rows`, in row order.

**Errors:** `ErrorKind::Input` when the matrix has no full column rank. `ErrorKind::Length` for a wrong size. `ErrorKind::Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```php
echo implode(",", LinalgSmall::projectionMatrix([1, 0], 2, 1)), "\n";
```

Output: `1,0,0,0`.

## Errors

Catch `RiceMath\LinalgSmall\LinalgException`. It has three read-only fields:
`kind` (an `ErrorKind`), `argument` and `reason`. They keep the fields of the C
error detail. The message has all three. The kinds are `Input`, `Length`,
`Overflow`, `NullPointer`, `Internal` and `Load`.
A negative dimension and an entry that is not an `int` are rejected in PHP with the same fields.

```php
<?php

declare(strict_types=1);

require __DIR__ . '/vendor/autoload.php';

use RiceMath\LinalgSmall\LinalgException;
use RiceMath\LinalgSmall\LinalgSmall;

try {
    LinalgSmall::solve([0], 1, [1]);
} catch (LinalgException $error) {
    echo $error->kind->value, " ", $error->argument, " ", $error->reason, "\n";
}
```

Output:

```text
INPUT a the matrix is singular
```

## Release notes

The first PHP version supplies all C functions through FFI, exact result objects,
structured errors, and library loading from a variable, a folder or the system.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
