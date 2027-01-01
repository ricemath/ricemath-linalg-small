# Perl library

**Languages:** [Blood](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-linalg-small/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-linalg-small/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-linalg-small/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-linalg-small/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-linalg-small/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-linalg-small/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-linalg-small/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-linalg-small/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-linalg-small/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-linalg-small/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-linalg-small/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-linalg-small/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-linalg-small/blob/main/vb/README.md)

The Perl module `Math::RiceMath::LinalgSmall` does exact arithmetic on small tables of whole numbers, called matrices. It gives exact answers: it never rounds. It calls the C library of this repository. See the [functions page](pages/functions.md) for each function in plain words.

You can find the determinant of a square matrix, solve a system of linear equations, find the adjugate, count the rank, reduce a matrix to its row echelon form, and get the characteristic polynomial.

## Install

Install the release with `cpanm Math::RiceMath::LinalgSmall@0.1.0`.

If the registry does not have this version, build it from the source:

1. Install the Perl module `FFI::Platypus` (version 2.00 or later). Tests also use `Test2::V0`.
2. Build the C library: `cargo build --release -p ricemath-linalg-small-capi`.
3. Put `perl/lib` in the Perl search path: `perl -Iperl/lib script.pl`.

The module finds the library `target/release/libricemath_linalg_small_capi.so`. To use another file, set the variable `RICEMATH_LINALG_SMALL_LIB` to its path. If the module cannot find the file, it throws `Math::RiceMath::LinalgSmall::Error::LibraryNotFound`.

## Quick start

A matrix is an array reference of whole numbers in row order. An integer result is a hash reference with `low` (unsigned 64 bits) and `high` (signed 64 bits). Its value is `high * 2**64 + low`.

```perl
use Math::RiceMath::LinalgSmall qw(rank);
print rank( [ 1, 2, 2, 4 ], 2, 2 ), "\n";
```

Output: `1`.

To catch an error, use `eval` and the method `isa`:

```perl
use Math::RiceMath::LinalgSmall qw(determinant);
my $caught = eval { determinant( [ 1, 2, 3 ], 2 ); 1 } ? undef : $@;
print $caught->kind_name, "\n" if ref $caught;
```

Output: `length`.

## Functions

| Function | Purpose |
|---|---|
| [`determinant`](#determinant) | Exact determinant of a square matrix. |
| [`rank`](#rank) | Number of independent rows. |
| [`rref`](#rref) | Reduced row echelon form with exact fractions. |
| [`characteristic_polynomial`](#characteristic_polynomial) | Coefficients of det(x I - A). |
| [`solve`](#solve) | Solution of `A x = b` as integers over one denominator. |
| [`adjugate`](#adjugate) | The adjugate matrix. |

In the examples below, `value` turns a small integer hash reference into a Perl number. It is defined in the Technical notes.

### `determinant`

**In plain words:** It gives the determinant of a square matrix of whole numbers. You need it to know if a matrix has an inverse and if a linear system has one answer.

**Call:** `determinant( $a, $n, $work )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `$a` | array ref of integers | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `$n` | integer | none | Number of rows and columns. | At least 0. |
| `$work` | integer | bytes | Scratch size. Optional. | The default is large enough. |

**Result:** An integer hash ref (`low`, `high`).

**Errors:** `Length` when the array length is not `n * n`. `Overflow` when a value needs more than 128 bits. Fix: give a matrix of the right size or smaller entries.

**Example:**

```perl
use Math::RiceMath::LinalgSmall qw(determinant);
sub value {
    my ($integer) = @_;
    return $integer->{high} < 0 ? -( ~$integer->{low} + 1 ) : $integer->{low};
}

print value( determinant( [ 3, 8, 4, 6 ], 2 ) ), "\n";
```

Output: `-14`.

**Method:** Exact integer elimination. The result is exact.

### `rank`

**In plain words:** It counts the independent rows of a matrix of whole numbers. You need it to know how many of your equations really add information.

**Call:** `rank( $a, $rows, $columns, $work )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `$a` | array ref of integers | none | The matrix in row order. | Length `rows * columns`. |
| `$rows` | integer | none | Number of rows. | At least 0. |
| `$columns` | integer | none | Number of columns. | At least 0. |
| `$work` | integer | bytes | Scratch size. Optional. | The default is large enough. |

**Result:** A Perl number.

**Errors:** `Length` when the array length is not `rows * columns`. `Overflow` when a value is too large. Fix: give a matrix of the right size.

**Example:**

```perl
use Math::RiceMath::LinalgSmall qw(rank);
print rank( [ 1, 0, 0, 1, 1, 1 ], 3, 2 ), "\n";
```

Output: `2`.

**Method:** Exact row reduction over the rational numbers.

### `rref`

**In plain words:** It reduces a matrix of whole numbers to its reduced row echelon form, with exact fractions. You need it to see which unknowns are free and what each other unknown depends on.

**Call:** `rref( $a, $rows, $columns, $out )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `$a` | array ref of integers | none | The matrix in row order. | Length `rows * columns`. |
| `$rows` | integer | none | Number of rows. | At least 0. |
| `$columns` | integer | none | Number of columns. | At least 0. |
| `$out` | integer | entries | Number of output fractions. Optional. | The default is `rows * columns`. |

**Result:** A hash ref. `rank` is the rank. `out` is an array ref of fractions in row order. Each fraction has `numerator` and `denominator`, which are integer hash refs.

**Errors:** `Length` when the sizes do not match. `Overflow` when a value is too large. Fix: give a matrix of the right size.

**Example:**

```perl
use Math::RiceMath::LinalgSmall qw(rref);
sub value {
    my ($integer) = @_;
    return $integer->{high} < 0 ? -( ~$integer->{low} + 1 ) : $integer->{low};
}

my $r = rref( [ 1, 2, 3, 4 ], 2, 2 );
print $r->{rank}, ' ', join( ' ', map { value( $_->{numerator} ) . '/' . value( $_->{denominator} ) } @{ $r->{out} } ), "\n";
```

Output: `2 1/1 0/1 0/1 1/1`.

**Method:** Exact Gauss-Jordan elimination with fractions.

### `characteristic_polynomial`

**In plain words:** It gives the characteristic polynomial of a square matrix of whole numbers. You need it to find the eigenvalues of a matrix.

**Call:** `characteristic_polynomial( $a, $n, $work, $out )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `$a` | array ref of integers | none | The matrix in row order. | Length `n * n`. |
| `$n` | integer | none | Number of rows and columns. | At least 0. |
| `$work` | integer | bytes | Scratch size. Optional. | The default is large enough. |
| `$out` | integer | entries | Number of coefficients. Optional. | The default is `n + 1`. |

**Result:** An array ref of `n + 1` integer hash refs, highest power first.

**Errors:** `Length` when the sizes do not match. `Overflow` when a coefficient needs more than 128 bits. Fix: give a smaller matrix.

**Example:**

```perl
use Math::RiceMath::LinalgSmall qw(characteristic_polynomial);
sub value {
    my ($integer) = @_;
    return $integer->{high} < 0 ? -( ~$integer->{low} + 1 ) : $integer->{low};
}

print join( ' ', map { value($_) } @{ characteristic_polynomial( [ 2, 1, 1, 3 ], 2 ) } ), "\n";
```

Output: `1 -5 5`.

**Method:** Exact integer arithmetic. No rounding.

### `solve`

**In plain words:** It solves a system of linear equations `A x = b` exactly. You need it when the answers must be exact fractions, not rounded decimals.

**Call:** `solve( $a, $n, $b, $work, $out )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `$a` | array ref of integers | none | The matrix in row order. | Length `n * n`. |
| `$n` | integer | none | Number of unknowns. | At least 0. |
| `$b` | array ref of integers | none | The right side. | Length `n`. |
| `$work` | integer | bytes | Scratch size. Optional. | The default is large enough. |
| `$out` | integer | entries | Number of numerators. Optional. | The default is `n`. |

**Result:** A hash ref. `out` holds `n` integer numerators. `denominator` is their positive common denominator.

**Errors:** `Length` when the sizes do not match. `InvalidInput` when the matrix has no inverse. `Overflow` when a value is too large. Fix: give a matrix with a non-zero determinant.

**Example:**

```perl
use Math::RiceMath::LinalgSmall qw(solve);
sub value {
    my ($integer) = @_;
    return $integer->{high} < 0 ? -( ~$integer->{low} + 1 ) : $integer->{low};
}

my $s = solve( [ 3, 8, 4, 6 ], 2, [ -14, 3 ] );
print join( ' ', map { value($_) } @{ $s->{out} } ), ' / ', value( $s->{denominator} ), "\n";
```

Output: `108 -65 / 14`.

**Method:** Exact elimination with integers and one common denominator.

### `adjugate`

**In plain words:** It gives the adjugate of a square matrix of whole numbers. You need it to write the inverse of a matrix as whole numbers over one determinant.

**Call:** `adjugate( $a, $n, $work, $out )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `$a` | array ref of integers | none | The matrix in row order. | Length `n * n`. |
| `$n` | integer | none | Number of rows and columns. | At least 0. |
| `$work` | integer | bytes | Scratch size. Optional. | The default is large enough. |
| `$out` | integer | entries | Number of output entries. Optional. | The default is `n * n`. |

**Result:** An array ref of integer hash refs in row order.

**Errors:** `Length` when the sizes do not match. `Overflow` when a value is too large. Fix: give a matrix of the right size.

**Example:**

```perl
use Math::RiceMath::LinalgSmall qw(adjugate);
sub value {
    my ($integer) = @_;
    return $integer->{high} < 0 ? -( ~$integer->{low} + 1 ) : $integer->{low};
}

print join( ' ', map { value($_) } @{ adjugate( [ 3, 8, 4, 6 ], 2 ) } ), "\n";
```

Output: `6 -8 -4 3`.

**Method:** Exact cofactor computation with integers.

### `inverse`

**In plain words:** The exact inverse of a square matrix, as fractions.

**Call:** `inverse( $a, $n )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `$a` | array ref of integers | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `$n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** an array ref of fractions (hash refs with `numerator` and `denominator`) of the inverse in row order.

**Errors:** `Length` when the matrix is not square or the length is wrong. `InvalidInput` for a singular matrix. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```perl
use Math::RiceMath::LinalgSmall qw(inverse);
print inverse( [ 2, 1, 5, 3 ], 2 )->[0]{numerator}{low}, "\n";
```

Output: `3`.

### `inverse_with_determinant`

**In plain words:** The inverse and the determinant.

**Call:** `inverse_with_determinant( $a, $n )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `$a` | array ref of integers | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `$n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** The inverse as an array ref of fractions (hash refs with `numerator` and `denominator`), and the determinant as an integer hash ref (`low`, `high`).

**Errors:** As `inverse`. Fix: give a matrix and sizes that fit the function.

**Example:**

```perl
use Math::RiceMath::LinalgSmall qw(inverse_with_determinant);
print inverse_with_determinant( [ 2, 0, 0, 2 ], 2 )->{determinant}{low}, "\n";
```

Output: `4`.

### `matrix_power`

**In plain words:** A square matrix to an integer power; a negative power uses the inverse.

**Call:** `matrix_power( $a, $n, $power )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `$a` | array ref of integers | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `$n` | integer | none | Number of rows and columns. | At least 0. |
| `$power` | integer | none | The power. | A whole number. A negative power uses the inverse. |

**Result:** an array ref of fractions (hash refs with `numerator` and `denominator`) of the matrix to the power, in row order.

**Errors:** `Length` for a wrong size. `InvalidInput` for a negative power of a singular matrix. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```perl
use Math::RiceMath::LinalgSmall qw(matrix_power);
print matrix_power( [ 1, 1, 0, 1 ], 2, 2 )->[1]{numerator}{low}, "\n";
```

Output: `2`.

### `trace`

**In plain words:** The sum of the diagonal.

**Call:** `trace( $a, $n )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `$a` | array ref of integers | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `$n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** The sum of the diagonal, as an integer hash ref (`low`, `high`).

**Errors:** `Length` when the matrix is not square. `Overflow` when the sum is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```perl
use Math::RiceMath::LinalgSmall qw(trace);
print trace( [ 1, 2, 3, 4 ], 2 )->{low}, "\n";
```

Output: `5`.

### `transpose`

**In plain words:** The transpose.

**Call:** `transpose( $a, $rows, $columns )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `$a` | array ref of integers | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `$rows` | integer | none | Number of rows. | At least 0. |
| `$columns` | integer | none | Number of columns. | At least 0. |

**Result:** an array ref of integer hash refs (`low`, `high`) of the transpose, with `columns` rows, in row order.

**Errors:** `Length` when the array length is not `rows * columns`. Fix: give a matrix and sizes that fit the function.

**Example:**

```perl
use Math::RiceMath::LinalgSmall qw(transpose);
print transpose( [ 1, 2, 3, 4, 5, 6 ], 2, 3 )->[1]{low}, "\n";
```

Output: `4`.

### `multiply`

**In plain words:** The product of an `r` by `k` and a `k` by `c` matrix, in `i128`.

**Call:** `multiply( $a, $rows, $k, $b, $columns )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `$a` | array ref of integers | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `$rows` | integer | none | Number of rows. | At least 0. |
| `$k` | integer | none | Columns of `a` and rows of `b`. | At least 0. |
| `$b` | array ref of integers | none | The right matrix in row order. | Length `k * columns`. Each entry fits in 64 bits. |
| `$columns` | integer | none | Number of columns of `b`. | At least 0. |

**Result:** an array ref of integer hash refs (`low`, `high`) of the product, `rows` by `columns`, in row order. Here `a` has `k` columns.

**Errors:** `Length` when a size is wrong. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```perl
use Math::RiceMath::LinalgSmall qw(multiply);
print multiply( [ 1, 2 ], 1, 2, [ 3, 4 ], 1 )->[0]{low}, "\n";
```

Output: `11`.

### `identity`

**In plain words:** The identity matrix.

**Call:** `identity( $n )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `$n` | integer | none | Size of the identity matrix. | At least 0. |

**Result:** an array ref of integer hash refs (`low`, `high`) of the identity matrix in row order.

**Errors:** `InvalidInput` when `n` is negative. Fix: give a matrix and sizes that fit the function.

**Example:**

```perl
use Math::RiceMath::LinalgSmall qw(identity);
print identity(2)->[0]{low}, "\n";
```

Output: `1`.

### `is_symmetric`

**In plain words:** Whether a square matrix equals its transpose.

**Call:** `is_symmetric( $a, $n )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `$a` | array ref of integers | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `$n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** 1 or 0: true when the matrix equals its transpose.

**Errors:** `Length` when the matrix is not square. Fix: give a matrix and sizes that fit the function.

**Example:**

```perl
use Math::RiceMath::LinalgSmall qw(is_symmetric);
print is_symmetric( [ 1, 2, 2, 1 ], 2 ), "\n";
```

Output: `1`.

### `is_positive_definite_exact`

**In plain words:** Whether a matrix is symmetric positive definite, with no tolerance.

**Call:** `is_positive_definite_exact( $a, $n )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `$a` | array ref of integers | none | The matrix in row order. | Length `n * n`. Each entry fits in 64 bits. |
| `$n` | integer | none | Number of rows and columns. | At least 0. |

**Result:** 1 or 0: true when the matrix is symmetric and positive definite.

**Errors:** `Length` when the matrix is not square. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```perl
use Math::RiceMath::LinalgSmall qw(is_positive_definite_exact);
print is_positive_definite_exact( [ 2, 0, 0, 2 ], 2 ), "\n";
```

Output: `1`.

### `nullspace`

**In plain words:** A basis of the null space, as fractions. Gives the nullity.

**Call:** `nullspace( $a, $rows, $columns )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `$a` | array ref of integers | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `$rows` | integer | none | Number of rows. | At least 0. |
| `$columns` | integer | none | Number of columns. | At least 0. |

**Result:** A basis of the null space as an array ref of fractions (hash refs with `numerator` and `denominator`), one vector of `columns` entries after another, and the nullity.

**Errors:** `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```perl
use Math::RiceMath::LinalgSmall qw(nullspace);
print nullspace( [ 1, 1 ], 1, 2 )->{nullity}, "\n";
```

Output: `1`.

### `nullspace_integer`

**In plain words:** The null space basis with whole numbers.

**Call:** `nullspace_integer( $a, $rows, $columns )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `$a` | array ref of integers | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `$rows` | integer | none | Number of rows. | At least 0. |
| `$columns` | integer | none | Number of columns. | At least 0. |

**Result:** A null space basis of whole numbers with no common factor in a vector, and the nullity.

**Errors:** `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```perl
use Math::RiceMath::LinalgSmall qw(nullspace_integer);
print nullspace_integer( [ 1, 1 ], 1, 2 )->{out}[0]{high}, "\n";
```

Output: `-1`.

### `column_space`

**In plain words:** A basis of the column space: the pivot columns of `a`. Gives the rank.

**Call:** `column_space( $a, $rows, $columns )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `$a` | array ref of integers | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `$rows` | integer | none | Number of rows. | At least 0. |
| `$columns` | integer | none | Number of columns. | At least 0. |

**Result:** The pivot columns as whole numbers, and the rank.

**Errors:** `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```perl
use Math::RiceMath::LinalgSmall qw(column_space);
print column_space( [ 1, 2, 2, 4 ], 2, 2 )->{rank}, "\n";
```

Output: `1`.

### `row_space`

**In plain words:** A basis of the row space: the non-zero rows of the reduced form. Gives the rank.

**Call:** `row_space( $a, $rows, $columns )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `$a` | array ref of integers | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `$rows` | integer | none | Number of rows. | At least 0. |
| `$columns` | integer | none | Number of columns. | At least 0. |

**Result:** The nonzero rows of the reduced row echelon form as an array ref of fractions (hash refs with `numerator` and `denominator`), and the rank.

**Errors:** `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```perl
use Math::RiceMath::LinalgSmall qw(row_space);
print row_space( [ 1, 2, 2, 4 ], 2, 2 )->{rank}, "\n";
```

Output: `1`.

### `rank_nullity`

**In plain words:** The rank and the nullity.

**Call:** `rank_nullity( $a, $rows, $columns )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `$a` | array ref of integers | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `$rows` | integer | none | Number of rows. | At least 0. |
| `$columns` | integer | none | Number of columns. | At least 0. |

**Result:** The rank and the nullity.

**Errors:** `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```perl
use Math::RiceMath::LinalgSmall qw(rank_nullity);
print rank_nullity( [ 1, 2, 2, 4 ], 2, 2 )->{nullity}, "\n";
```

Output: `1`.

### `solve_general`

**In plain words:** The general solution of `A x = b`: a particular solution (free unknowns 0) and a null space basis, or `Inconsistent`.

**Call:** `solve_general( $a, $rows, $columns, $b )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `$a` | array ref of integers | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `$rows` | integer | none | Number of rows. | At least 0. |
| `$columns` | integer | none | Number of columns. | At least 0. |
| `$b` | array ref of integers | none | The right side. | Length `rows`. Each entry fits in 64 bits. |

**Result:** One particular solution and a null space basis as an array ref of fractions (hash refs with `numerator` and `denominator`). There is no result (empty, NULL or undef) when the system has no solution.

**Errors:** `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```perl
use Math::RiceMath::LinalgSmall qw(solve_general);
print solve_general( [2], 1, 1, [3] )->{particular}[0]{numerator}{low}, "\n";
```

Output: `3`.

### `least_squares_exact`

**In plain words:** The exact least-squares solution from the normal equations `A'A x = A'b`.

**Call:** `least_squares_exact( $a, $rows, $columns, $b )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `$a` | array ref of integers | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `$rows` | integer | none | Number of rows. | At least 0. |
| `$columns` | integer | none | Number of columns. | At least 0. |
| `$b` | array ref of integers | none | The right side. | Length `rows`. Each entry fits in 64 bits. |

**Result:** an array ref of fractions (hash refs with `numerator` and `denominator`) of the exact least-squares solution, one for each column.

**Errors:** `InvalidInput` when the matrix has no full column rank. `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```perl
use Math::RiceMath::LinalgSmall qw(least_squares_exact);
print least_squares_exact( [ 1, 1 ], 2, 1, [ 1, 3 ] )->[0]{numerator}{low}, "\n";
```

Output: `2`.

### `residual_exact`

**In plain words:** The residual `b - A x` and its squared norm.

**Call:** `residual_exact( $a, $rows, $columns, $b, $x )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `$a` | array ref of integers | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `$rows` | integer | none | Number of rows. | At least 0. |
| `$columns` | integer | none | Number of columns. | At least 0. |
| `$b` | array ref of integers | none | The right side. | Length `rows`. Each entry fits in 64 bits. |
| `$x` | array ref of fractions | none | One fraction for each column. | Length `columns`. |

**Result:** The residual `b - A x` as an array ref of fractions (hash refs with `numerator` and `denominator`), and its squared length as one fraction.

**Errors:** `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```perl
use Math::RiceMath::LinalgSmall qw(residual_exact);
print residual_exact( [1], 1, 1, [3], [ { numerator => 2, denominator => 1 } ] )->{squared_norm}{numerator}{low}, "\n";
```

Output: `1`.

### `projection_matrix`

**In plain words:** The projection matrix `A (A'A)^-1 A'`.

**Call:** `projection_matrix( $a, $rows, $columns )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `$a` | array ref of integers | none | The matrix in row order. | Length `rows * columns`. Each entry fits in 64 bits. |
| `$rows` | integer | none | Number of rows. | At least 0. |
| `$columns` | integer | none | Number of columns. | At least 0. |

**Result:** an array ref of fractions (hash refs with `numerator` and `denominator`) of the projection onto the column space, `rows` by `rows`, in row order.

**Errors:** `InvalidInput` when the matrix has no full column rank. `Length` for a wrong size. `Overflow` when a value is too large. Fix: give a matrix and sizes that fit the function.

**Example:**

```perl
use Math::RiceMath::LinalgSmall qw(projection_matrix);
print projection_matrix( [ 1, 0 ], 2, 1 )->[0]{numerator}{low}, "\n";
```

Output: `1`.

## Errors

A non-zero C status throws an object of a subclass of `Math::RiceMath::LinalgSmall::Error`. Test it with `->isa`.

| Class | Status | Cause |
|---|---|---|
| `InvalidInput` | 1 | The input is not valid, for example a matrix with no inverse. |
| `Length` | 2 | An array has the wrong length. |
| `Overflow` | 3 | A value needs more than 128 bits. |
| `NullPointer` | 4 | A pointer was null. |
| `Internal` | 5 | An internal fault. |
| `LibraryNotFound` | none | The C library file is missing. |

The object has the methods `status`, `kind`, `kind_name`, `field`, `reason` and `message`. It prints as its message.

## Number types

Entries are signed 64-bit integers. Results are 128-bit integers, as a hash ref with `low` and `high`. Numbers that need more than 128 bits give an `Overflow` error.

## Accuracy

All results are exact. The library never rounds.

## Release notes

Version 0.1.0.

## Help

Read the POD in `perl/lib/Math/RiceMath/LinalgSmall.pm`. See [the C API](c-api.md) for the C library.

## Technical notes

The module binds the C library with `FFI::Platypus`. Each function builds C records for the matrix, the scratch buffer and the output, and reads the C detail on error.

The gate runs these steps for `perl/`: `perl -c` and `podchecker`, `perlcritic` at severity 3, `perltidy` with no change, and `prove` on `perl/t`. A lint exception is written as `## no critic (Policy::Name) -- reason`.

The test `perl/t/20-docs.t` runs the example and compares its output with the block below. The test `perl/t/21-dist.t` runs `perl Makefile.PL`, `make distcheck` and `make dist` in a temporary copy.

The helper `value` in the examples is:

```perl
sub value {
    my ($integer) = @_;
    return $integer->{high} < 0 ? -( ~$integer->{low} + 1 ) : $integer->{low};
}
```

### Example

The script `perl/examples/example.pl`:

```perl
package main;

use strict;
use warnings;
use Math::RiceMath::LinalgSmall qw(determinant rank solve characteristic_polynomial);

# Small values only: high is 0 or -1, so a negative value is minus the two-complement of low.
sub value {
    my ($integer) = @_;
    return $integer->{high} < 0 ? -( ~$integer->{low} + 1 ) : $integer->{low};
}

print 'determinant: ', value( determinant( [ 3, 8, 4, 6 ], 2 ) ), "\n";
print 'rank: ',        rank( [ 1, 2, 2, 4 ], 2, 2 ),              "\n";

my $solution = solve( [ 3, 8, 4, 6 ], 2, [ -14, 3 ] );
print 'solve: ', join( ' ', map { value($_) } @{ $solution->{out} } ), ' / ',
    value( $solution->{denominator} ), "\n";

my $poly = characteristic_polynomial( [ 2, 1, 1, 3 ], 2 );
print 'polynomial: ', join( ' ', map { value($_) } @{$poly} ), "\n";

my $caught = eval { determinant( [ 1, 2, 3 ], 2 ); 1 } ? undef : $@;
if ( ref $caught && $caught->isa('Math::RiceMath::LinalgSmall::Error') ) {
    print 'error: ', $caught->kind_name, "\n";
}

1;
```

<!-- expected output of perl/examples/example.pl -->
```text
determinant: -14
rank: 1
solve: 108 -65 / 14
polynomial: 1 -5 5
error: length
```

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
