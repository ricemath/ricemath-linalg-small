# Perl library

**Languages:** [Blood](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-linalg-small/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-linalg-small/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-linalg-small/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-linalg-small/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-linalg-small/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-linalg-small/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-linalg-small/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-linalg-small/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-linalg-small/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-linalg-small/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-linalg-small/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-linalg-small/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-linalg-small/blob/main/vb/README.md)

The Perl module `Math::RiceMath::LinalgSmall` does exact arithmetic on small tables of whole numbers, called matrices. It gives exact answers: it never rounds. It calls the C library of this repository. See the [functions page](pages/functi <<cut 41 chars by kit>>

You can find the determinant of a square matrix, solve a system of linear equations, find the adjugate, count the rank, reduce a matrix to its row echelon form, and get the characteristic polynomial.

## Install

Install the release with `cpanm Math::RiceMath::LinalgSmall@0.1.0`.

If the registry does not have this version, build it from the source:

1. Install the Perl module `FFI::Platypus` (version 2.00 or later). Tests also use `Test2::V0`.
2. Build the C library: `cargo build --release -p ricemath-linalg-small-capi`.
3. Put `perl/lib` in the Perl search path: `perl -Iperl/lib script.pl`.

The module finds the library `target/release/libricemath_linalg_small_capi.so`. To use another file, set the variable `RICEMATH_LINALG_SMALL_LIB` to its path. If the module cannot find the file, it throws `Math::RiceMath::LinalgSmall::Error <<cut 19 chars by kit>>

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

**Result:** an array ref of fractions (hash refs with `numer
KIT NOTE, NOT FILE CONTENT: this output was shortened by the kit; the file on disk is whole; show a part with sed -n A,Bp FILE (kit removed 19301 bytes)

## Release notes

The [change log](https://github.com/ricemath/ricemath-linalg-small/blob/main/CHANGELOG.md) lists what is new in each version.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
