# MATLAB and Octave library

**Languages:** [Blood](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-linalg-small/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-linalg-small/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-linalg-small/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-linalg-small/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-linalg-small/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-linalg-small/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-linalg-small/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-linalg-small/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-linalg-small/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-linalg-small/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-linalg-small/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-linalg-small/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-linalg-small/blob/main/vb/README.md)

This library does exact arithmetic on small tables of whole numbers, called matrices. It gives exact answers: it never rounds. In MATLAB and Octave you call it as `ricemath.linalgsmall.<name>`. Each call goes to the C library through one MEX file. The MATLAB code does no math.

With it you can:

- Find the determinant of a square matrix.
- Solve a system of linear equations. Each answer is a fraction over one common denominator.
- Find the adjugate of a matrix, even when the matrix has no inverse.
- Count the independent rows of a matrix (the rank).
- Reduce a matrix to its reduced row echelon form with exact fractions.
- Get the coefficients of the characteristic polynomial of a square matrix.

The [functions page](pages/functions.md) explains each function in plain words.

## Install

Build it from a clone of the repository.

**Build with Octave.** Octave 8.0.0 or newer is needed. Run these commands in the repository folder:

```text
cargo build --release -p ricemath-linalg-small-capi
mkdir -p target/matlab
mkoctfile --mex -Icapi/include -Imatlab/src -Imatlab/generated matlab/src/mex_core.c target/release/libricemath_linalg_small_capi.a -ldl -lpthread -lm -o target/matlab/ricemath_linalgsmall_mex.mex
```

Then add the folders to the path in Octave:

```matlab
addpath('matlab/src', 'matlab/generated', 'target/matlab');
```

**Install as an Octave package.** `build_pkg` makes the file `ricemath-linalgsmall-<version>.tar.gz` in a folder that you choose. It writes nothing into the repository:

```matlab
addpath('matlab/pkg');
tarball = build_pkg('target/matlab/package', 'target/matlab/ricemath_linalgsmall_mex.mex');
pkg install -local target/matlab/package/ricemath-linalgsmall-0.1.0.tar.gz
pkg load ricemath-linalgsmall
```

**Build with MATLAB.** Use the `mex` command with the same C files and the same static library:

```text
mex -Icapi/include -Imatlab/src -Imatlab/generated matlab/src/mex_core.c target/release/libricemath_linalg_small_capi.a -output ricemath_linalgsmall_mex
```

## Quick start

The script `matlab/examples/example.m` has five calls and one error. The error uses the form with two outputs:

```matlab
% EXAMPLE Typical calls of ricemath.linalgsmall and one error in the two-output form.
%   Run it after addpath of matlab/src, matlab/generated and the folder of the MEX file.
%
% Inputs: none.
% Outputs: text on the screen.
% Errors: none.
%
% Copyright (c) 2026 Kevin J. Rice
a = [2 1; 1 3];
d = ricemath.linalgsmall.determinant(a);
fprintf('determinant = %.12g\n', double(d.result.low));
s = ricemath.linalgsmall.solve(a, [3; 5]);
fprintf('solve: numerators = %.12g %.12g, denominator = %.12g\n', ...
        double(s.out.low), double(s.result.low));
k = ricemath.linalgsmall.rank([1 2; 2 4; 0 1]);
fprintf('rank = %.12g\n', k.result);
p = ricemath.linalgsmall.characteristic_polynomial([-1 0; 0 -2]);
fprintf('characteristic polynomial = %.12g %.12g %.12g\n', double(p.out.low));
j = ricemath.linalgsmall.adjugate([2 0; 0 3]);
fprintf('adjugate diagonal = %.12g %.12g\n', double(j.out.low(1, 1)), double(j.out.low(2, 2)));
[r, err] = ricemath_linalgsmall_call('solve', [0], [0]);
fprintf('error: result empty = %d, kind = %s, status = %d\n', ...
        isempty(r), err.kind_name, err.status);
fprintf('error: message = %s\n', err.message);
```

<!-- expected output of matlab/examples/example.m -->

```text
determinant = 5
solve: numerators = 4 7, denominator = 5
rank = 2
characteristic polynomial = 1 3 2
adjugate diagonal = 3 2
error: result empty = 1, kind = invalid_input, status = 1
error: message = a: the matrix is singular
```

## Functions

All inputs are real arrays of type double. A matrix has no physical unit. Each function returns a struct. The C field names are the field names.

| Function | C export | Call | Result fields |
|---|---|---|---|
| `determinant` | `rm_linalgsmall_determinant` | `r = ricemath.linalgsmall.determinant(a)` | `result` |
| `solve` | `rm_linalgsmall_solve` | `r = ricemath.linalgsmall.solve(a, b)` | `out`, `result` |
| `adjugate` | `rm_linalgsmall_adjugate` | `r = ricemath.linalgsmall.adjugate(a)` | `out` |
| `rank` | `rm_linalgsmall_rank` | `r = ricemath.linalgsmall.rank(a)` | `result` |
| `rref` | `rm_linalgsmall_rref` | `r = ricemath.linalgsmall.rref(a)` | `result`, `out.numerator`, `out.denominator` |
| `characteristic_polynomial` | `rm_linalgsmall_characteristic_polynomial` | `r = ricemath.linalgsmall.characteristic_polynomial(a)` | `out` |
| `version` | none (the gateway) | `v = ricemath.linalgsmall.version()` | text |

### `determinant`

**In plain words:** It gives the determinant of a square matrix as one exact whole number.

**Call:** `r = ricemath.linalgsmall.determinant(a)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | double matrix | none | the square matrix | whole numbers that fit in int64; rows equal columns |

**Result:** `r.result` is a big integer (see Number types).

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:linalgsmall:invalid_input` | the matrix is not square, or an entry is not a whole number | give a square matrix of whole numbers |
| `ricemath:linalgsmall:overflow` | the exact value does not fit in 128 bits | use smaller entries |

**Example:**

```matlab
r = ricemath.linalgsmall.determinant([2 1; 1 3]);
disp(r.result.low)
```

```text
5
```

**Method:** The C library uses the Bareiss method with exact 128-bit integers.

### `solve`

**In plain words:** It solves `a x = b`. The answers are the numerators in `out`. All share the denominator in `result`.

**Call:** `r = ricemath.linalgsmall.solve(a, b)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | double matrix | none | the square matrix of the system | whole numbers; the determinant is not 0 |
| `b` | double column | none | the right side | whole numbers; one entry for each row of `a` |

**Result:** `r.out` holds the numerators, one for each unknown. `r.result` is the common denominator. It is above 0 and has no common factor with all numerators.

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:linalgsmall:invalid_input` | the matrix is singular or not square, or an entry is not a whole number | change the system |
| `ricemath:linalgsmall:length` | `b` has the wrong length | give one entry for each row |
| `ricemath:linalgsmall:overflow` | a value does not fit in 128 bits | use smaller entries |

**Example:**

```matlab
r = ricemath.linalgsmall.solve([2 1; 1 3], [3; 5]);
disp(r.out.low')
disp(r.result.low)
```

```text
  4  7
5
```

**Method:** The C library uses exact integer elimination and divides out the common factor.

### `adjugate`

**In plain words:** It gives the adjugate matrix. The matrix times its adjugate is the determinant times the identity matrix.

**Call:** `r = ricemath.linalgsmall.adjugate(a)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | double matrix | none | the square matrix | whole numbers that fit in int64 |

**Result:** `r.out` is a matrix of big integers, the same size as `a`.

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:linalgsmall:invalid_input` | the matrix is not square, or an entry is not a whole number | give a square matrix of whole numbers |
| `ricemath:linalgsmall:overflow` | a value does not fit in 128 bits | use smaller entries |

**Example:**

```matlab
r = ricemath.linalgsmall.adjugate([2 0; 0 3]);
disp(r.out.low)
```

```text
  3  0
  0  2
```

**Method:** The C library finds each entry as a signed minor with exact integers.

### `rank`

**In plain words:** It counts the rows of a matrix that do not depend on the other rows.

**Call:** `r = ricemath.linalgsmall.rank(a)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | double matrix | none | any matrix | whole numbers that fit in int64 |

**Result:** `r.result` is the rank, a double.

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:linalgsmall:invalid_input` | an entry is not a whole number | use whole numbers |
| `ricemath:linalgsmall:overflow` | a value does not fit in 128 bits | use smaller entries |

**Example:**

```matlab
r = ricemath.linalgsmall.rank([1 2; 2 4; 0 1]);
disp(r.result)
```

```text
2
```

**Method:** The C library eliminates with exact fractions and counts the pivots.

### `rref`

**In plain words:** It reduces a matrix to its reduced row echelon form. Each entry is an exact fraction.

**Call:** `r = ricemath.linalgsmall.rref(a)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | double matrix | none | any matrix | whole numbers that fit in int64 |

**Result:** `r.result` is the rank. `r.out.numerator` and `r.out.denominator` are matrices of big integers, the same size as `a`. The denominator is above 0.

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:linalgsmall:invalid_input` | an entry is not a whole number | use whole numbers |
| `ricemath:linalgsmall:overflow` | a value does not fit in 128 bits | use smaller entries |

**Example:**

```matlab
r = ricemath.linalgsmall.rref([2 4]);
disp(r.out.numerator.low)
disp(r.out.denominator.low)
```

```text
  1  2
  1  1
```

**Method:** The C library uses Gauss-Jordan elimination with reduced fractions.

### `characteristic_polynomial`

**In plain words:** It gives the coefficients of `det(x I - A)`, from the highest power to the lowest.

**Call:** `r = ricemath.linalgsmall.characteristic_polynomial(a)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `a` | double matrix | none | the square matrix | whole numbers that fit in int64; rows equal columns |

**Result:** `r.out` is a column of n + 1 big integers.

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:linalgsmall:invalid_input` | the matrix is not square, or an entry is not a whole number | give a square matrix of whole numbers |
| `ricemath:linalgsmall:overflow` | a value does not fit in 128 bits | use smaller entries |

**Example:**

```matlab
r = ricemath.linalgsmall.characteristic_polynomial([-1 0; 0 -2]);
disp(r.out.low')
```

```text
  1  3  2
```

**Method:** The C library uses an exact division-free method on integers.

### `inverse`

**In plain words:** The exact inverse of a square matrix, as fractions.

**Call:** `r = ricemath.linalgsmall.inverse(a)`

**Inputs:** `a`: a square matrix of whole numbers. No physical units.

**Result:** `r.out` holds the fractions of the inverse, in row order. `r.counts` has the two counts of the C function. Each fraction has a numerator and a denominator, each a struct with `low` and `high`.

**Errors:** `ricemath:linalgsmall:invalid_input`, `length`, `overflow`, `null_pointer` and `internal`, as for the other functions.

**Example:**

```matlab
r = ricemath.linalgsmall.inverse([2 1; 5 3]);
disp(r.counts)
```

```text
0 4
```

### `inverse_with_determinant`

**In plain words:** The inverse and the determinant.

**Call:** `r = ricemath.linalgsmall.inverse_with_determinant(a)`

**Inputs:** `a`: a square matrix of whole numbers. No physical units.

**Result:** `r.out` holds the inverse fractions in row order, then the determinant. `r.counts` has the two counts of the C function. Each fraction has a numerator and a denominator, each a struct with `low` and `high`.

**Errors:** `ricemath:linalgsmall:invalid_input`, `length`, `overflow`, `null_pointer` and `internal`, as for the other functions.

**Example:**

```matlab
r = ricemath.linalgsmall.inverse_with_determinant([2 1; 5 3]);
disp(r.counts)
```

```text
0 5
```

### `matrix_power`

**In plain words:** A square matrix to an integer power; a negative power uses the inverse.

**Call:** `r = ricemath.linalgsmall.matrix_power(a, p)`

**Inputs:** `a`: a square matrix of whole numbers. `p`: a whole power, may be negative. No physical units.

**Result:** `r.out` holds the fractions of a to the power p. `r.counts` has the two counts of the C function. Each fraction has a numerator and a denominator, each a struct with `low` and `high`.

**Errors:** `ricemath:linalgsmall:invalid_input`, `length`, `overflow`, `null_pointer` and `internal`, as for the other functions.

**Example:**

```matlab
r = ricemath.linalgsmall.matrix_power([1 1; 0 1], 3);
disp(r.counts)
```

```text
0 4
```

### `trace`

**In plain words:** The sum of the diagonal.

**Call:** `r = ricemath.linalgsmall.trace(a)`

**Inputs:** `a`: a square matrix of whole numbers. No physical units.

**Result:** `r.out` holds the trace. `r.counts` has the two counts of the C function. Each fraction has a numerator and a denominator, each a struct with `low` and `high`.

**Errors:** `ricemath:linalgsmall:invalid_input`, `length`, `overflow`, `null_pointer` and `internal`, as for the other functions.

**Example:**

```matlab
r = ricemath.linalgsmall.trace([1 2; 3 4]);
disp(r.counts)
```

```text
0 1
```

### `transpose`

**In plain words:** The transpose.

**Call:** `r = ricemath.linalgsmall.transpose(a)`

**Inputs:** `a`: a matrix of whole numbers. No physical units.

**Result:** `r.out` holds the transpose in row order. `r.counts` has the two counts of the C function. Each fraction has a numerator and a denominator, each a struct with `low` and `high`.

**Errors:** `ricemath:linalgsmall:invalid_input`, `length`, `overflow`, `null_pointer` and `internal`, as for the other functions.

**Example:**

```matlab
r = ricemath.linalgsmall.transpose([1 2 3; 4 5 6]);
disp(r.counts)
```

```text
0 6
```

### `multiply`

**In plain words:** The product of an `r` by `k` and a `k` by `c` matrix, in `i128`.

**Call:** `r = ricemath.linalgsmall.multiply(a, b)`

**Inputs:** `a`: a matrix of whole numbers. `b`: a matrix with as many rows as a has columns. No physical units.

**Result:** `r.out` holds the product in row order. `r.counts` has the two counts of the C function. Each fraction has a numerator and a denominator, each a struct with `low` and `high`.

**Errors:** `ricemath:linalgsmall:invalid_input`, `length`, `overflow`, `null_pointer` and `internal`, as for the other functions.

**Example:**

```matlab
r = ricemath.linalgsmall.multiply([1 2; 3 4], [1 0; 0 1]);
disp(r.counts)
```

```text
0 4
```

### `identity`

**In plain words:** The identity matrix.

**Call:** `r = ricemath.linalgsmall.identity(n)`

**Inputs:** `n`: the size, a whole number. No physical units.

**Result:** `r.out` holds the identity matrix in row order. `r.counts` has the two counts of the C function. Each fraction has a numerator and a denominator, each a struct with `low` and `high`.

**Errors:** `ricemath:linalgsmall:invalid_input`, `length`, `overflow`, `null_pointer` and `internal`, as for the other functions.

**Example:**

```matlab
r = ricemath.linalgsmall.identity(3);
disp(r.counts)
```

```text
0 9
```

### `is_symmetric`

**In plain words:** Whether a square matrix equals its transpose.

**Call:** `r = ricemath.linalgsmall.is_symmetric(a)`

**Inputs:** `a`: a square matrix of whole numbers. No physical units.

**Result:** `r.counts(1)` is 1 if the matrix is symmetric, else 0. `r.counts` has the two counts of the C function. Each fraction has a numerator and a denominator, each a struct with `low` and `high`.

**Errors:** `ricemath:linalgsmall:invalid_input`, `length`, `overflow`, `null_pointer` and `internal`, as for the other functions.

**Example:**

```matlab
r = ricemath.linalgsmall.is_symmetric([1 2; 2 1]);
disp(r.counts(1))
```

```text
1
```

### `is_positive_definite_exact`

**In plain words:** Whether a matrix is symmetric positive definite, with no tolerance.

**Call:** `r = ricemath.linalgsmall.is_positive_definite_exact(a)`

**Inputs:** `a`: a square matrix of whole numbers. No physical units.

**Result:** `r.counts(1)` is 1 if the matrix is positive definite, else 0. `r.counts` has the two counts of the C function. Each fraction has a numerator and a denominator, each a struct with `low` and `high`.

**Errors:** `ricemath:linalgsmall:invalid_input`, `length`, `overflow`, `null_pointer` and `internal`, as for the other functions.

**Example:**

```matlab
r = ricemath.linalgsmall.is_positive_definite_exact([2 1; 1 2]);
disp(r.counts(1))
```

```text
1
```

### `nullspace`

**In plain words:** A basis of the null space, as fractions. Gives the nullity.

**Call:** `r = ricemath.linalgsmall.nullspace(a)`

**Inputs:** `a`: a matrix of whole numbers. No physical units.

**Result:** `r.counts(1)` is the nullity. `r.out` holds the basis fractions. `r.counts` has the two counts of the C function. Each fraction has a numerator and a denominator, each a struct with `low` and `high`.

**Errors:** `ricemath:linalgsmall:invalid_input`, `length`, `overflow`, `null_pointer` and `internal`, as for the other functions.

**Example:**

```matlab
r = ricemath.linalgsmall.nullspace([1 2; 2 4]);
disp(r.counts(1))
```

```text
1
```

### `nullspace_integer`

**In plain words:** The null space basis with whole numbers.

**Call:** `r = ricemath.linalgsmall.nullspace_integer(a)`

**Inputs:** `a`: a matrix of whole numbers. No physical units.

**Result:** `r.counts(1)` is the nullity. `r.out` holds the whole-number basis. `r.counts` has the two counts of the C function. Each fraction has a numerator and a denominator, each a struct with `low` and `high`.

**Errors:** `ricemath:linalgsmall:invalid_input`, `length`, `overflow`, `null_pointer` and `internal`, as for the other functions.

**Example:**

```matlab
r = ricemath.linalgsmall.nullspace_integer([1 2; 2 4]);
disp(r.counts(1))
```

```text
1
```

### `column_space`

**In plain words:** A basis of the column space: the pivot columns of `a`. Gives the rank.

**Call:** `r = ricemath.linalgsmall.column_space(a)`

**Inputs:** `a`: a matrix of whole numbers. No physical units.

**Result:** `r.counts(1)` is the rank. `r.out` holds the basis. `r.counts` has the two counts of the C function. Each fraction has a numerator and a denominator, each a struct with `low` and `high`.

**Errors:** `ricemath:linalgsmall:invalid_input`, `length`, `overflow`, `null_pointer` and `internal`, as for the other functions.

**Example:**

```matlab
r = ricemath.linalgsmall.column_space([1 2; 2 4]);
disp(r.counts(1))
```

```text
1
```

### `row_space`

**In plain words:** A basis of the row space: the non-zero rows of the reduced form. Gives the rank.

**Call:** `r = ricemath.linalgsmall.row_space(a)`

**Inputs:** `a`: a matrix of whole numbers. No physical units.

**Result:** `r.counts(1)` is the rank. `r.out` holds the basis fractions. `r.counts` has the two counts of the C function. Each fraction has a numerator and a denominator, each a struct with `low` and `high`.

**Errors:** `ricemath:linalgsmall:invalid_input`, `length`, `overflow`, `null_pointer` and `internal`, as for the other functions.

**Example:**

```matlab
r = ricemath.linalgsmall.row_space([1 2; 2 4]);
disp(r.counts(1))
```

```text
1
```

### `rank_nullity`

**In plain words:** The rank and the nullity.

**Call:** `r = ricemath.linalgsmall.rank_nullity(a)`

**Inputs:** `a`: a matrix of whole numbers. No physical units.

**Result:** `r.counts(1)` is the rank. `r.out` holds the nullity. `r.counts` has the two counts of the C function. Each fraction has a numerator and a denominator, each a struct with `low` and `high`.

**Errors:** `ricemath:linalgsmall:invalid_input`, `length`, `overflow`, `null_pointer` and `internal`, as for the other functions.

**Example:**

```matlab
r = ricemath.linalgsmall.rank_nullity([1 2; 2 4]);
disp(r.counts(1))
```

```text
1
```

### `solve_general`

**In plain words:** The general solution of `A x = b`: a particular solution (free unknowns 0) and a null space basis, or `Inconsistent`.

**Call:** `r = ricemath.linalgsmall.solve_general(a, b)`

**Inputs:** `a`: a matrix of whole numbers. `b`: a vector with one entry per row. No physical units.

**Result:** `r.counts(1)` is the nullity plus 1, or 0 when there is no solution. `r.out` holds the particular solution, then the basis. `r.counts` has the two counts of the C function. Each fraction has a numerator and a denominator, each a struct with `low` and `high`.

**Errors:** `ricemath:linalgsmall:invalid_input`, `length`, `overflow`, `null_pointer` and `internal`, as for the other functions.

**Example:**

```matlab
r = ricemath.linalgsmall.solve_general([1 1; 2 2], [2; 4]);
disp(r.counts(1))
```

```text
2
```

### `least_squares_exact`

**In plain words:** The exact least-squares solution from the normal equations `A'A x = A'b`.

**Call:** `r = ricemath.linalgsmall.least_squares_exact(a, b)`

**Inputs:** `a`: a matrix of whole numbers. `b`: a vector with one entry per row. No physical units.

**Result:** `r.out` holds the fractions of the best fit x. `r.counts` has the two counts of the C function. Each fraction has a numerator and a denominator, each a struct with `low` and `high`.

**Errors:** `ricemath:linalgsmall:invalid_input`, `length`, `overflow`, `null_pointer` and `internal`, as for the other functions.

**Example:**

```matlab
r = ricemath.linalgsmall.least_squares_exact([1 0; 0 1; 1 1], [1; 2; 3]);
disp(r.counts(2))
```

```text
2
```

### `residual_exact`

**In plain words:** The residual `b - A x` and its squared norm.

**Call:** `r = ricemath.linalgsmall.residual_exact(a, b, xn, xd)`

**Inputs:** `a`: a matrix of whole numbers. `b`: a vector. `xn`, `xd`: numerators and positive denominators of x. No physical units.

**Result:** `r.out` holds b - A x, then its squared norm. `r.counts` has the two counts of the C function. Each fraction has a numerator and a denominator, each a struct with `low` and `high`.

**Errors:** `ricemath:linalgsmall:invalid_input`, `length`, `overflow`, `null_pointer` and `internal`, as for the other functions.

**Example:**

```matlab
r = ricemath.linalgsmall.residual_exact([1 0; 0 1], [1; 2], [1; 2], [1; 1]);
disp(r.counts(2))
```

```text
3
```

### `projection_matrix`

**In plain words:** The projection matrix `A (A'A)^-1 A'`.

**Call:** `r = ricemath.linalgsmall.projection_matrix(a)`

**Inputs:** `a`: a matrix of whole numbers. No physical units.

**Result:** `r.out` holds the projection matrix in row order. `r.counts` has the two counts of the C function. Each fraction has a numerator and a denominator, each a struct with `low` and `high`.

**Errors:** `ricemath:linalgsmall:invalid_input`, `length`, `overflow`, `null_pointer` and `internal`, as for the other functions.

**Example:**

```matlab
r = ricemath.linalgsmall.projection_matrix([1; 1]);
disp(r.counts(2))
```

```text
4
```

## Errors

A call with one output raises an error. The identifier is `ricemath:linalgsmall:<kind>`. The kind is one of `internal`, `invalid_input`, `length`, `overflow` or `null_pointer`.

A call with two outputs never raises a C error. Use `ricemath_linalgsmall_call`:

```matlab
[r, err] = ricemath_linalgsmall_call('determinant', [1 2 3]);
disp(err.message)
```

```text
a: matrix must be square
```

`r` is `[]` and `err` is a struct with `status`, `kind_name`, `message`, `argument` and `reason`. For the kind `length` it also has `expected` and `found`. On success `err` is `[]`.

## Number types

Inputs are double. An entry must be a whole number that fits in int64. A double holds whole numbers exactly up to 2^53, so give larger values only when they are exact doubles.

A big integer is a struct with two fields: `low` (uint64) and `high` (int64). The value is `high * 2^64 + low`. For a small positive value, `high` is 0 and `low` is the value. For a small negative value, `high` is -1 and `low` is 2^64 plus the value. For example, -14 has `low` 18446744073709551602 and `high` -1.

For a matrix result, `low` and `high` are matrices of the same size. A rank is a plain double.

## Accuracy

Every result is exact. The library does not round. When an exact value does not fit in 128 bits, the call fails with `overflow`.

## Release notes

Version 0.1.0. There is no File Exchange upload.

## Help

Run `help ricemath.linalgsmall.determinant` for the text of one function. The [functions page](pages/functions.md) has the mathematics. The [C API](c-api.md) has the C exports.

## Technical notes

### Lint and tests

The gate runs these steps for the MATLAB files:

- `miss_hit` (`mh_style`, `mh_lint`, `mh_metric --ci`) on `matlab/`.
- The C lint of the MEX gateway `matlab/src/mex_core.c`.
- `tools/matlab/gen_mex.py --check`: the files in `matlab/generated/` match the C header.
- The Octave tests `matlab/tests/test_*.m`, which include the replay of every fixture row with the same bits, codes and messages as the Rust core. `test_docs.m` keeps this page equal to the example. `test_pkg.m` builds and installs the package in a temporary folder.

A lint exception is written as `%| pragma Justify(mh_metric, "<metric>", "<reason>");` or `% mh:ignore_style -- <reason>`.

**Bits.** The MEX file stores each 128-bit integer as two 64-bit fields, `low` and `high`, with no loss.

**Source files.** `matlab/generated/` is written by `tools/matlab/gen_mex.py`. Do not edit it by hand.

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
