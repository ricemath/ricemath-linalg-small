# ricemath_linalg_small for Fortran

**Languages:** [Blood](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-linalg-small/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-linalg-small/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-linalg-small/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-linalg-small/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-linalg-small/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-linalg-small/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-linalg-small/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-linalg-small/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-linalg-small/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-linalg-small/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-linalg-small/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-linalg-small/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-linalg-small/blob/main/vb/README.md)
[JavaScript and TypeScript](../wasm/js/README.md) | [Python](../python/README.md) |
[R](../r/README.md) | Fortran | [C# and .NET](../csharp/README.md)

Exact linear algebra for small integer matrices. This module calls the C library
with `iso_c_binding`. It gives exact answers and never rounds.

## Install

Build from the full source repository on Linux.
You need Rust 1.85 or later, Cargo, gfortran and fpm on PATH.
The build uses no network. Run these commands from the repository root:

```sh
cargo build --offline --locked --release --manifest-path capi/Cargo.toml
cd fortran
fpm test --compiler gfortran \
  --link-flag "-L$PWD/../target/release -Wl,-rpath,$PWD/../target/release"
fpm install --compiler gfortran --prefix "$HOME/.local" \
  --link-flag "-L$PWD/../target/release -Wl,-rpath,$PWD/../target/release"
```

Use `ricemath_linalg_small` in your Fortran program.
Add the installed module directory to the compiler search path.
Link both `libricemath_linalg_small.a` and the C library.
For example, after installation, from the repository root:

```sh
gfortran -I "$HOME/.local/include" fortran/example/determinant.f90 \
  -L "$HOME/.local/lib" -lricemath_linalg_small \
  -L "$PWD/target/release" -lricemath_linalg_small_capi \
  -Wl,-rpath,"$PWD/target/release" -ldl -lpthread -lm -o target/fortran-example
target/fortran-example
```

Keep the C shared library at that path when you run the program.
The fpm package has no Fortran package dependencies.
Use the same compiler for the module and your program.

## Example

This complete program finds the determinant of a 1 by 1 matrix.
The same program is in `example/determinant.f90`.

```fortran
program example
  use, intrinsic :: iso_c_binding
  use ricemath_linalg_small
  implicit none
  integer(c_int64_t), target :: entries(1) = [2_c_int64_t]
  integer(c_int8_t), target :: bytes(31)
  type(rm_linalgsmall_integer), target :: value
  type(rm_linalgsmall_detail), target :: detail
  type(rm_linalgsmall_matrix) :: a
  type(rm_linalgsmall_buffer) :: work
  integer(c_int32_t) :: status

  a = rm_linalgsmall_matrix(c_loc(entries), 1_c_size_t, 1_c_size_t, 1_c_size_t)
  work = rm_linalgsmall_buffer(c_loc(bytes), int(size(bytes), c_size_t))
  status = rm_linalgsmall_determinant(a, work, c_loc(value), c_loc(detail))
  if (status == RM_SUCCESS) then
    ! This example's result fits in the signed low word.
    print '(I0)', value%low
  else
    print '(A,I0)', 'Status: ', status
    print '(*(A))', detail%argument
    print '(*(A))', detail%reason
  end if
end program
```

Output:

```text
2
```

## Inputs and results

All inputs are dimensionless integers. There are no physical units.
Matrix entries use `integer(c_int64_t)` in a flat array, row by row.
Fortran arrays with two dimensions use column order. Do not pass them as row order.
Dimensions and lengths use `integer(c_size_t)` and must be nonnegative.

All C names keep their `rm_linalgsmall_` prefix.
The types have the same names and fields as the [C header](../capi/include/ricemath_linalg_small.h).
Each array descriptor has `data`, made with `c_loc`, and `len`.
A matrix also has `rows` and `columns`.
Lengths count entries. The work buffer length counts bytes.

Give each object passed to `c_loc` the `target` attribute.
Keep all memory live and contiguous until the call returns.
Input, work, output, scalar result and detail memory must not overlap.
Use `c_null_ptr` for an empty array or optional detail.
A scalar result pointer is required, even for an empty matrix.
The caller owns every buffer. These bindings do not allocate memory or stop the program.

An `rm_linalgsmall_integer` stores a signed 128-bit result in two words.
Its value is `high * 2^64 + unsigned(low)`.
Fortran stores `low` in `integer(c_int64_t)` to preserve its bits.
A negative `low` does not mean that the full result is negative.
Do not print or calculate with `low` alone unless the full result fits in a signed
64-bit integer. The example has that property.
An `rm_linalgsmall_rational` has `numerator` and `denominator` fields.
Each is an `rm_linalgsmall_integer`. A denominator is positive.

Use the following sufficient work sizes. Arithmetic must fit in `c_size_t`.
Here `len` is the number of matrix entries and `n` is its row count.

| Function | Work bytes |
|---|---|
| determinant, rank | `16 * len + 15` |
| solve | `16 * (n * (n + 1) + n) + 15` |
| adjugate, rref | `32 * len + 15` |
| characteristic_polynomial | `16 * (2 * len + n + 1) + 15` |

### rm_linalgsmall_determinant(a, work, result, detail)

It gives the determinant of a square matrix of whole numbers. You need it to know if a matrix has an inverse and if a linear system has one answer.

`a` has `n * n` entries. `result` points to one `rm_linalgsmall_integer`.
The determinant of the 0 by 0 matrix is 1.

### rm_linalgsmall_solve(a, b, work, out, result, detail)

It solves a system of linear equations `A x = b` exactly. You need it when the answers must be exact fractions, not rounded decimals.

`a` is square. `b` is an `rm_linalgsmall_input` with `n` entries.
`out` is an `rm_linalgsmall_integers` with space for `n` numerators.
`result` points to their common denominator, an `rm_linalgsmall_integer`.
The denominator is positive. The numerators and denominator have no common factor.
A singular matrix is an error. The empty solution has denominator 1.

### rm_linalgsmall_adjugate(a, work, out, detail)

It gives the adjugate of a square matrix of whole numbers. You need it to write the inverse of a matrix as whole numbers over one determinant.

`a` is square. `out` is an `rm_linalgsmall_integers` with space for `a%len`
entries, in row order. A singular matrix is allowed.
The adjugate of a 1 by 1 matrix is 1. The empty adjugate has no entries.

### rm_linalgsmall_characteristic_polynomial(a, work, out, detail)

It gives the characteristic polynomial of a square matrix of whole numbers. You need it to find the eigenvalues of a matrix.

`a` is square. `out` is an `rm_linalgsmall_integers` with space for `n + 1`
coefficients of `det(x I - A)`, highest power first.
The first coefficient is 1. The empty matrix has polynomial 1.

### rm_linalgsmall_rank(a, work, result, detail)

It counts the independent rows of a matrix of whole numbers. You need it to know how many of your equations really add information.

`a` can be rectangular. `result` points to an `integer(c_size_t)`.
The rank is over the rationals. An empty matrix has rank 0.

### rm_linalgsmall_rref(a, work, out, result, detail)

It reduces a matrix of whole numbers to its reduced row echelon form, with exact fractions. You need it to see which unknowns are free and what each other unknown depends on.

`a` can be rectangular. `out` is an `rm_linalgsmall_rationals` with space for
`a%len` reduced fractions, in row order. Zero is 0/1.
`result` points to an `integer(c_size_t)` for the rank.
An empty matrix has rank 0 and no fractions.

### rm_linalgsmall_inverse(a, b, x, param, out, counts, detail)

**In plain words:** The exact inverse of a square matrix, as fractions.

**Inputs:** `a`, `b`, `x`, `param`, `out`, `counts`, `detail` as in the C header function `rm_python_inverse`. No physical units. `a` and `b` hold whole numbers. `x` and `out` hold fractions. `counts` is a `c_size_t` array of two items. Meaning of this function: `a`: a square matrix of whole numbers.

**Result:** `out` holds the fractions of the inverse, in row order. `counts(1)` is the primary count and `counts(2)` the number of fractions written. The return value is `RM_SUCCESS` or a status code.

**Example:** call `status = rm_linalgsmall_inverse(a, b, x, param, out, c_loc(counts), c_loc(detail))`. The tests `test/spaces.f90` and `test/errors_spaces.f90` run it.

### rm_linalgsmall_inverse_with_determinant(a, b, x, param, out, counts, detail)

**In plain words:** The inverse and the determinant.

**Inputs:** `a`, `b`, `x`, `param`, `out`, `counts`, `detail` as in the C header function `rm_python_inverse_with_determinant`. No physical units. `a` and `b` hold whole numbers. `x` and `out` hold fractions. `counts` is a `c_size_t` array of two items. Meaning of this function: `a`: a square matrix of whole numbers.

**Result:** `out` holds the inverse fractions in row order, then the determinant. `counts(1)` is the primary count and `counts(2)` the number of fractions written. The return value is `RM_SUCCESS` or a status code.

**Example:** call `status = rm_linalgsmall_inverse_with_determinant(a, b, x, param, out, c_loc(counts), c_loc(detail))`. The tests `test/spaces.f90` and `test/errors_spaces.f90` run it.

### rm_linalgsmall_matrix_power(a, b, x, param, out, counts, detail)

**In plain words:** A square matrix to an integer power; a negative power uses the inverse.

**Inputs:** `a`, `b`, `x`, `param`, `out`, `counts`, `detail` as in the C header function `rm_python_matrix_power`. No physical units. `a` and `b` hold whole numbers. `x` and `out` hold fractions. `counts` is a `c_size_t` array of two items. Meaning of this function: `a`: a square matrix of whole numbers. `p`: a whole power, may be negative.

**Result:** `out` holds the fractions of a to the power p. `counts(1)` is the primary count and `counts(2)` the number of fractions written. The return value is `RM_SUCCESS` or a status code.

**Example:** call `status = rm_linalgsmall_matrix_power(a, b, x, param, out, c_loc(counts), c_loc(detail))`. The tests `test/spaces.f90` and `test/errors_spaces.f90` run it.

### rm_linalgsmall_trace(a, b, x, param, out, counts, detail)

**In plain words:** The sum of the diagonal.

**Inputs:** `a`, `b`, `x`, `param`, `out`, `counts`, `detail` as in the C header function `rm_python_trace`. No physical units. `a` and `b` hold whole numbers. `x` and `out` hold fractions. `counts` is a `c_size_t` array of two items. Meaning of this function: `a`: a square matrix of whole numbers.

**Result:** `out` holds the trace. `counts(1)` is the primary count and `counts(2)` the number of fractions written. The return value is `RM_SUCCESS` or a status code.

**Example:** call `status = rm_linalgsmall_trace(a, b, x, param, out, c_loc(counts), c_loc(detail))`. The tests `test/spaces.f90` and `test/errors_spaces.f90` run it.

### rm_linalgsmall_transpose(a, b, x, param, out, counts, detail)

**In plain words:** The transpose.

**Inputs:** `a`, `b`, `x`, `param`, `out`, `counts`, `detail` as in the C header function `rm_python_transpose`. No physical units. `a` and `b` hold whole numbers. `x` and `out` hold fractions. `counts` is a `c_size_t` array of two items. Meaning of this function: `a`: a matrix of whole numbers.

**Result:** `out` holds the transpose in row order. `counts(1)` is the primary count and `counts(2)` the number of fractions written. The return value is `RM_SUCCESS` or a status code.

**Example:** call `status = rm_linalgsmall_transpose(a, b, x, param, out, c_loc(counts), c_loc(detail))`. The tests `test/spaces.f90` and `test/errors_spaces.f90` run it.

### rm_linalgsmall_multiply(a, b, x, param, out, counts, detail)

**In plain words:** The product of an `r` by `k` and a `k` by `c` matrix, in `i128`.

**Inputs:** `a`, `b`, `x`, `param`, `out`, `counts`, `detail` as in the C header function `rm_python_multiply`. No physical units. `a` and `b` hold whole numbers. `x` and `out` hold fractions. `counts` is a `c_size_t` array of two items. Meaning of this function: `a`: a matrix of whole numbers. `b`: a matrix with as many rows as a has columns.

**Result:** `out` holds the product in row order. `counts(1)` is the primary count and `counts(2)` the number of fractions written. The return value is `RM_SUCCESS` or a status code.

**Example:** call `status = rm_linalgsmall_multiply(a, b, x, param, out, c_loc(counts), c_loc(detail))`. The tests `test/spaces.f90` and `test/errors_spaces.f90` run it.

### rm_linalgsmall_identity(a, b, x, param, out, counts, detail)

**In plain words:** The identity matrix.

**Inputs:** `a`, `b`, `x`, `param`, `out`, `counts`, `detail` as in the C header function `rm_python_identity`. No physical units. `a` and `b` hold whole numbers. `x` and `out` hold fractions. `counts` is a `c_size_t` array of two items. Meaning of this function: `n`: the size, a whole number.

**Result:** `out` holds the identity matrix in row order. `counts(1)` is the primary count and `counts(2)` the number of fractions written. The return value is `RM_SUCCESS` or a status code.

**Example:** call `status = rm_linalgsmall_identity(a, b, x, param, out, c_loc(counts), c_loc(detail))`. The tests `test/spaces.f90` and `test/errors_spaces.f90` run it.

### rm_linalgsmall_is_symmetric(a, b, x, param, out, counts, detail)

**In plain words:** Whether a square matrix equals its transpose.

**Inputs:** `a`, `b`, `x`, `param`, `out`, `counts`, `detail` as in the C header function `rm_python_is_symmetric`. No physical units. `a` and `b` hold whole numbers. `x` and `out` hold fractions. `counts` is a `c_size_t` array of two items. Meaning of this function: `a`: a square matrix of whole numbers.

**Result:** `counts`(1)` is 1 if the matrix is symmetric, else 0. `counts(1)` is the primary count and `counts(2)` the number of fractions written. The return value is `RM_SUCCESS` or a status code.

**Example:** call `status = rm_linalgsmall_is_symmetric(a, b, x, param, out, c_loc(counts), c_loc(detail))`. The tests `test/spaces.f90` and `test/errors_spaces.f90` run it.

### rm_linalgsmall_is_positive_definite_exact(a, b, x, param, out, counts, detail)

**In plain words:** Whether a matrix is symmetric positive definite, with no tolerance.

**Inputs:** `a`, `b`, `x`, `param`, `out`, `counts`, `detail` as in the C header function `rm_python_is_positive_definite_exact`. No physical units. `a` and `b` hold whole numbers. `x` and `out` hold fractions. `counts` is a `c_size_t` array of two items. Meaning of this function: `a`: a square matrix of whole numbers.

**Result:** `counts`(1)` is 1 if the matrix is positive definite, else 0. `counts(1)` is the primary count and `counts(2)` the number of fractions written. The return value is `RM_SUCCESS` or a status code.

**Example:** call `status = rm_linalgsmall_is_positive_definite_exact(a, b, x, param, out, c_loc(counts), c_loc(detail))`. The tests `test/spaces.f90` and `test/errors_spaces.f90` run it.

### rm_linalgsmall_nullspace(a, b, x, param, out, counts, detail)

**In plain words:** A basis of the null space, as fractions. Gives the nullity.

**Inputs:** `a`, `b`, `x`, `param`, `out`, `counts`, `detail` as in the C header function `rm_python_nullspace`. No physical units. `a` and `b` hold whole numbers. `x` and `out` hold fractions. `counts` is a `c_size_t` array of two items. Meaning of this function: `a`: a matrix of whole numbers.

**Result:** `counts`(1)` is the nullity. `out` holds the basis fractions. `counts(1)` is the primary count and `counts(2)` the number of fractions written. The return value is `RM_SUCCESS` or a status code.

**Example:** call `status = rm_linalgsmall_nullspace(a, b, x, param, out, c_loc(counts), c_loc(detail))`. The tests `test/spaces.f90` and `test/errors_spaces.f90` run it.

### rm_linalgsmall_nullspace_integer(a, b, x, param, out, counts, detail)

**In plain words:** The null space basis with whole numbers.

**Inputs:** `a`, `b`, `x`, `param`, `out`, `counts`, `detail` as in the C header function `rm_python_nullspace_integer`. No physical units. `a` and `b` hold whole numbers. `x` and `out` hold fractions. `counts` is a `c_size_t` array of two items. Meaning of this function: `a`: a matrix of whole numbers.

**Result:** `counts`(1)` is the nullity. `out` holds the whole-number basis. `counts(1)` is the primary count and `counts(2)` the number of fractions written. The return value is `RM_SUCCESS` or a status code.

**Example:** call `status = rm_linalgsmall_nullspace_integer(a, b, x, param, out, c_loc(counts), c_loc(detail))`. The tests `test/spaces.f90` and `test/errors_spaces.f90` run it.

### rm_linalgsmall_column_space(a, b, x, param, out, counts, detail)

**In plain words:** A basis of the column space: the pivot columns of `a`. Gives the rank.

**Inputs:** `a`, `b`, `x`, `param`, `out`, `counts`, `detail` as in the C header function `rm_python_column_space`. No physical units. `a` and `b` hold whole numbers. `x` and `out` hold fractions. `counts` is a `c_size_t` array of two items. Meaning of this function: `a`: a matrix of whole numbers.

**Result:** `counts`(1)` is the rank. `out` holds the basis. `counts(1)` is the primary count and `counts(2)` the number of fractions written. The return value is `RM_SUCCESS` or a status code.

**Example:** call `status = rm_linalgsmall_column_space(a, b, x, param, out, c_loc(counts), c_loc(detail))`. The tests `test/spaces.f90` and `test/errors_spaces.f90` run it.

### rm_linalgsmall_row_space(a, b, x, param, out, counts, detail)

**In plain words:** A basis of the row space: the non-zero rows of the reduced form. Gives the rank.

**Inputs:** `a`, `b`, `x`, `param`, `out`, `counts`, `detail` as in the C header function `rm_python_row_space`. No physical units. `a` and `b` hold whole numbers. `x` and `out` hold fractions. `counts` is a `c_size_t` array of two items. Meaning of this function: `a`: a matrix of whole numbers.

**Result:** `counts`(1)` is the rank. `out` holds the basis fractions. `counts(1)` is the primary count and `counts(2)` the number of fractions written. The return value is `RM_SUCCESS` or a status code.

**Example:** call `status = rm_linalgsmall_row_space(a, b, x, param, out, c_loc(counts), c_loc(detail))`. The tests `test/spaces.f90` and `test/errors_spaces.f90` run it.

### rm_linalgsmall_rank_nullity(a, b, x, param, out, counts, detail)

**In plain words:** The rank and the nullity.

**Inputs:** `a`, `b`, `x`, `param`, `out`, `counts`, `detail` as in the C header function `rm_python_rank_nullity`. No physical units. `a` and `b` hold whole numbers. `x` and `out` hold fractions. `counts` is a `c_size_t` array of two items. Meaning of this function: `a`: a matrix of whole numbers.

**Result:** `counts`(1)` is the rank. `out` holds the nullity. `counts(1)` is the primary count and `counts(2)` the number of fractions written. The return value is `RM_SUCCESS` or a status code.

**Example:** call `status = rm_linalgsmall_rank_nullity(a, b, x, param, out, c_loc(counts), c_loc(detail))`. The tests `test/spaces.f90` and `test/errors_spaces.f90` run it.

### rm_linalgsmall_solve_general(a, b, x, param, out, counts, detail)

**In plain words:** The general solution of `A x = b`: a particular solution (free unknowns 0) and a null space basis, or `Inconsistent`.

**Inputs:** `a`, `b`, `x`, `param`, `out`, `counts`, `detail` as in the C header function `rm_python_solve_general`. No physical units. `a` and `b` hold whole numbers. `x` and `out` hold fractions. `counts` is a `c_size_t` array of two items. Meaning of this function: `a`: a matrix of whole numbers. `b`: a vector with one entry per row.

**Result:** `counts`(1)` is the nullity plus 1, or 0 when there is no solution. `out` holds the particular solution, then the basis. `counts(1)` is the primary count and `counts(2)` the number of fractions written. The return value is `RM_SUCCESS` or a status code.

**Example:** call `status = rm_linalgsmall_solve_general(a, b, x, param, out, c_loc(counts), c_loc(detail))`. The tests `test/spaces.f90` and `test/errors_spaces.f90` run it.

### rm_linalgsmall_least_squares_exact(a, b, x, param, out, counts, detail)

**In plain words:** The exact least-squares solution from the normal equations `A'A x = A'b`.

**Inputs:** `a`, `b`, `x`, `param`, `out`, `counts`, `detail` as in the C header function `rm_python_least_squares_exact`. No physical units. `a` and `b` hold whole numbers. `x` and `out` hold fractions. `counts` is a `c_size_t` array of two items. Meaning of this function: `a`: a matrix of whole numbers. `b`: a vector with one entry per row.

**Result:** `out` holds the fractions of the best fit x. `counts(1)` is the primary count and `counts(2)` the number of fractions written. The return value is `RM_SUCCESS` or a status code.

**Example:** call `status = rm_linalgsmall_least_squares_exact(a, b, x, param, out, c_loc(counts), c_loc(detail))`. The tests `test/spaces.f90` and `test/errors_spaces.f90` run it.

### rm_linalgsmall_residual_exact(a, b, x, param, out, counts, detail)

**In plain words:** The residual `b - A x` and its squared norm.

**Inputs:** `a`, `b`, `x`, `param`, `out`, `counts`, `detail` as in the C header function `rm_python_residual_exact`. No physical units. `a` and `b` hold whole numbers. `x` and `out` hold fractions. `counts` is a `c_size_t` array of two items. Meaning of this function: `a`: a matrix of whole numbers. `b`: a vector. `xn`, `xd`: numerators and positive denominators of x.

**Result:** `out` holds b - A x, then its squared norm. `counts(1)` is the primary count and `counts(2)` the number of fractions written. The return value is `RM_SUCCESS` or a status code.

**Example:** call `status = rm_linalgsmall_residual_exact(a, b, x, param, out, c_loc(counts), c_loc(detail))`. The tests `test/spaces.f90` and `test/errors_spaces.f90` run it.

### rm_linalgsmall_projection_matrix(a, b, x, param, out, counts, detail)

**In plain words:** The projection matrix `A (A'A)^-1 A'`.

**Inputs:** `a`, `b`, `x`, `param`, `out`, `counts`, `detail` as in the C header function `rm_python_projection_matrix`. No physical units. `a` and `b` hold whole numbers. `x` and `out` hold fractions. `counts` is a `c_size_t` array of two items. Meaning of this function: `a`: a matrix of whole numbers.

**Result:** `out` holds the projection matrix in row order. `counts(1)` is the primary count and `counts(2)` the number of fractions written. The return value is `RM_SUCCESS` or a status code.

**Example:** call `status = rm_linalgsmall_projection_matrix(a, b, x, param, out, c_loc(counts), c_loc(detail))`. The tests `test/spaces.f90` and `test/errors_spaces.f90` run it.

## Errors

Every function returns an `integer(c_int32_t)` status. Check it before you use outputs.

| Constant | Value | Meaning |
|---|---|---|
| `RM_SUCCESS` | 0 | Success |
| `RM_INVALID_INPUT` | 1 | Invalid input, such as a singular solve |
| `RM_LENGTH` | 2 | Wrong input length, short output or short work buffer |
| `RM_OVERFLOW` | 3 | A value or size does not fit |
| `RM_NULL_POINTER` | 4 | A required pointer is null |
| `RM_INTERNAL` | 5 | Internal error |

`detail` points to an `rm_linalgsmall_detail`, or is `c_null_ptr`.
Its `kind` is the status. `argument` and `reason` are fixed arrays of C characters.
Read each array up to its first `c_null_char`.
For example, a short matrix input gives `a` and `wrong length`.
A singular solve gives `a` and `the matrix is singular`.
On success both text fields are empty.
On error, result scalars and output arrays stay unchanged. Work and detail can change.
You can report the status and continue, as the example shows.

## Release notes

Version 0.1.0 adds all six C functions through `iso_c_binding`.
It preserves exact integer words and fractions and returns C status codes.

## Source and licence

[Source folder](https://github.com/ricemath/ricemath-linalg-small/tree/main/fortran).
MIT. Copyright (c) 2026 Kevin J. Rice.

## Technical notes

The gate builds and runs the same program in `example/determinant.f90`.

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
