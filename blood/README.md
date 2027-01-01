# ricemath-linalg-small for Blood

**Languages:** [Blood](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-linalg-small/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-linalg-small/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-linalg-small/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-linalg-small/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-linalg-small/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-linalg-small/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-linalg-small/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-linalg-small/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-linalg-small/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-linalg-small/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-linalg-small/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-linalg-small/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-linalg-small/blob/main/vb/README.md)

Blood itself is pre-alpha, changes often and is not for production use.
This package is tested with Blood 0.0.25 only.

The package computes exact linear algebra for small integer matrices.
It gives determinants, solutions, ranks, echelon forms, inverses, and subspaces.
It is written in Blood. It calls no C or Rust library.

## Install

Blood has no package registry. Add the Git repository from your application folder.
Use a full commit to pin the source. This example pins a commit that contains the native package:

```sh
blood pkg add https://github.com/ricemath/ricemath-linalg-small.git --rev=109a54c82d3062800aba507263393c3c20b4465d --path=blood/linalg_small
```

Alternatively, use `--tag=TAG` with a tag that you have checked exists and contains the package.
Do not combine `--tag` and `--rev`. `--path` selects the package folder in the repository.
See `blood pkg add --help` and `blood guide packages` for the command syntax.
Git access is needed for installation. The tests run offline after the compiler and source are present.

## Complete example

The [example folder](https://github.com/ricemath/ricemath-linalg-small/tree/main/blood/example)
is a workspace member. Its `package.blood` is:

```blood
Package {
    name: "example"
    entry: "example.main"
    deps: [Dep { name: "ricemath_linalg_small" }]
    caps: [.Stdio]
}
```

Its `main.blood` is:

```blood
namespace example

pub fn main() -> u8 {
    provide { std.sys.Host } {
        let a: [i64; 4] = [3, 8, 4, 6]
        let det = ricemath_linalg_small.replay_value("determinant", 2, a, [], 4, 0)
        let solution = ricemath_linalg_small.replay_value("solve", 2, a, [-14, 3], 6, 2)
        let rank = ricemath_linalg_small.replay_echelon("rank", 2, a, 2, 4, 0)
        let message = match try ricemath_linalg_small.is_symmetric([1, 2, 3], 2) {
            .Ok(value) => "symmetric: ${value}",
            .Err(error) => "error: ${error}",
        }
        std.sys.Stdio.write_out("determinant: ${det}\nsolution (denominator;numerators): ${solution}\nrank: ${rank}\n${message}\n") catch { error => {
            std.sys.Stdio.eprintln("example: ${error}")
            return 1
        } }
        0
    }
}
```

From the repository root, build and run it:

```sh
mkdir -p target
(
    cd blood
    ulimit -v 8388608
    export BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1
    nice -n 10 blood build example.main -o ../target/blood-example
    nice -n 10 ../target/blood-example
)
```

Output:

```text
determinant: -14
solution (denominator;numerators): 14;108,-65
rank: 2
error: a: length 3, expected 4
```

## Errors and number types

A failing native function has `fails { Error }`. Use `try` and match `.Ok(value)` or `.Err(error)`.
The example prints the error with string interpolation. It names the argument, its actual length, and its required length.
`InvalidInput` names an argument and its rule. `Length` gives expected and found lengths.
`Overflow` names the function whose exact result or dimension does not fit.
`Singular` means that a square matrix has no inverse.
`RankDeficient` means that a matrix does not have full column rank. `Write` means that a writer failed.

Inputs are flat lists of `i64`, row by row. Dimensions and buffer lengths are `u64` counts.
The package uses a private `Word` for signed 128-bit values and a private `Fraction` for reduced fractions.
The low-level functions below use these types. External programs cannot name or construct these private types.
Use the public text adapters below for calls that need them. Each adapter creates its buffers inside the package.
The adapters return exact decimal text, not a rounded floating-point value.

All entries are pure numbers with no physical unit. Dimensions, ranks, and buffer lengths count items.
A caller that attaches physical units must keep those units consistent across rows and columns.

## Functions

All names are in `ricemath_linalg_small`. In the descriptions below, `Word` and `Fraction` refer to the private types above.
`work`, `det_work`, and `gram` are scratch buffers. `out` and `particular` receive results.

### determinant

**In plain words:** It gives the determinant of a square matrix of whole numbers. You need it to know if a matrix has an inverse and if a linear system has one answer.

**Inputs:**
- `a`: the matrix, a list of `n * n` `i64` entries, row by row. Any `i64` value is allowed.
- `n`: the number of rows and columns, a `u64`. `n = 0` is allowed.
- `work`: a buffer of at least `n * n` `Word` items. Its content after the call has no meaning.

**Result:** The determinant, as a `Word`. The determinant of the 0 by 0 matrix is 1.

**It fails when:** `a` does not have `n * n` items, or `work` has fewer than `n * n` items (`Length`). A product of two minors does not fit in `Word` (`Overflow`).

[Blood signature and buffer rules](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/linalg_small/determinant.blood).

### characteristic_polynomial

**In plain words:** It gives the characteristic polynomial of a square matrix of whole numbers. You need it to find the eigenvalues of a matrix.

**Inputs:**
- `a`: the matrix, a list of `n * n` `i64` entries, row by row. Any `i64` value is allowed.
- `n`: the number of rows and columns, a `u64`. `n = 0` is allowed.
- `work`: a buffer of at least `2 * n * n` `Word` items. Its content after the call has no meaning.
- `out`: a buffer of at least `n + 1` `Word` items. The call writes the first `n + 1`.

**Result:** Nothing, but `out[..=n]` holds the coefficients of `det(x I − A)`, highest power first. The first one is 1. For the 0 by 0 matrix the polynomial is 1.

**It fails when:** `a` does not have `n * n` items, `work` has fewer than `2 * n * n` items, or `out` has fewer than `n + 1` items (`Length`). A product, a sum or a coefficient does not fit in `Word` (`Overflow`). After an error the content of `out` has no meaning.

[Blood signature and buffer rules](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/linalg_small/polynomial.blood).

### solve

**In plain words:** It solves a system of linear equations `A x = b` exactly. You need it when the answers must be exact fractions, not rounded decimals.

**Inputs:**
- `a`: the matrix of the left sides, a list of `n * n` `i64` entries, row by row.
- `n`: the number of equations and unknowns, a `u64`. `n = 0` is allowed.
- `b`: the right sides, a list of exactly `n` `i64` items.
- `work`: a buffer of at least `n * (n + 1)` `Word` items. Its content after the call has no meaning.
- `out`: a buffer of at least `n` `Word` items. The numerators of `x` go to `out[..n]`.

**Result:** The common denominator, a `Word` above 0. The numerators and the denominator have no common factor, so `x[i] = out[i] / denominator`. For `n = 0` the result is 1. On a failure, treat the output buffer as unusable.

**It fails when:** `a` does not have `n * n` items, `b` does not have `n` items, `work` has fewer than `n * (n + 1)` items or `out` has fewer than `n` items (`Length`). The determinant of `a` is 0 (`Singular`). An exact inner value does not fit in `Word` (`Overflow`).

[Blood signature and buffer rules](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/linalg_small/solve.blood).

### adjugate

**In plain words:** It gives the adjugate of a square matrix of whole numbers. You need it to write the inverse of a matrix as whole numbers over one determinant.

**Inputs:**
- `a`: the matrix, a list of `n * n` `i64` entries, row by row.
- `n`: the number of rows and columns, a `u64`. `n = 0` is allowed.
- `work`: a buffer of at least `n * n` `Word` items. Its content after the call has no meaning.
- `out`: a buffer of at least `n * n` `Word` items. The adjugate goes there, row by row.

**Result:** Nothing, but `out[..n * n]` holds the adjugate, so that `a` times the adjugate is the determinant times the identity. It exists for a singular matrix too. The adjugate of a 1 by 1 matrix is 1. The adjugate of the 0 by 0 matrix has no items. When the function returns an error, `out` has no meaning.

**It fails when:** `a` does not have `n * n` items, or `work` or `out` has fewer than `n * n` items (`Length`). An exact inner value does not fit in `Word` (`Overflow`).

[Blood signature and buffer rules](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/linalg_small/solve.blood).

### rank

**In plain words:** It counts the independent rows of a matrix of whole numbers. You need it to know how many of your equations really add information.

**Inputs:**
- `a`: the matrix, a list of `rows * columns` `i64` entries, row by row.
- `rows`: the number of rows, a `u64`.
- `columns`: the number of columns, a `u64`.
- `work`: a buffer of at least `rows * columns` `Word` items. Its content after the call has no meaning. Extra items are unchanged.

**Result:** The rank over the rationals, a `u64`. A matrix with `rows` or `columns` equal to 0 has rank 0.

**It fails when:** `a` does not have `rows * columns` items, or `work` is too short (`Length`). The shape does not fit in `u64`, or an exact inner value does not fit in `Word` (`Overflow`).

[Blood signature and buffer rules](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/linalg_small/echelon.blood).

### rref

**In plain words:** It reduces a matrix of whole numbers to its reduced row echelon form, with exact fractions. You need it to see which unknowns are free and what each other unknown depends on.

**Inputs:**
- `a`: the matrix, a list of `rows * columns` `i64` entries, row by row.
- `rows`: the number of rows, a `u64`.
- `columns`: the number of columns, a `u64`.
- `out`: a buffer of at least `rows * columns` `Fraction` items. The initial values are ignored. Extra items are unchanged.

**Result:** The rank, a `u64`. The echelon form is in `out[..rows * columns]`, row by row. Each fraction is reduced and has a positive denominator. A matrix with `rows` or `columns` equal to 0 has rank 0. On a length or shape error `out` is unchanged. On an arithmetic overflow its matrix entries have no meaning.

**It fails when:** `a` does not have `rows * columns` items, or `out` is too short (`Length`). The shape does not fit in `u64`, or an exact inner value does not fit in `Word` (`Overflow`).

[Blood signature and buffer rules](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/linalg_small/echelon.blood).

### inverse

**In plain words:** The exact inverse of a square matrix, as fractions.

**Call:** `inverse(a, n, work, out)`

**Result and input shape:** The first n*n items of out hold the inverse as reduced fractions. A singular input fails with Singular.

**Inputs:** `a`: `n * n` `i64` entries. `n`: size, above 0. `work`: at least `2 * n * n` `Fraction` items. `out`: at least `n * n` `Fraction` items.

**It fails when:** `Length`; `InvalidInput` for `n = 0`; `Singular`; `Overflow`.

[Blood signature and buffer rules](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/linalg_small/inverse.blood).

### inverse_with_determinant

**In plain words:** The inverse and the determinant.

**Call:** `inverse_with_determinant(a, n, work, det_work, out)`

**Result and input shape:** The return value is the determinant as a Word. The first n*n items of out hold the inverse.

**Inputs:** As `inverse`, plus `det_work`: at least `n * n` `Word` items.

**It fails when:** As `inverse`.

[Blood signature and buffer rules](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/linalg_small/inverse.blood).

### matrix_power

**In plain words:** A square matrix to an integer power; a negative power uses the inverse.

**Call:** `matrix_power(a, n, power, work, out)`

**Result and input shape:** a has n*n i64 entries. n is above 0. The first n*n items of out hold A to the given integer power.

**Inputs:** `power`: an `i64`. `work`: at least `5 * n * n` `Fraction` items. `out`: at least `n * n` `Fraction` items.

**It fails when:** `Length`; `InvalidInput`; `Singular` (negative power); `Overflow`.

[Blood signature and buffer rules](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/linalg_small/inverse.blood).

### trace

**In plain words:** The sum of the diagonal.

**Call:** `trace(a, n)`

**Result and input shape:** n is the square size. The return value is the diagonal sum as a Word.

**Inputs:** `a`: `n * n` entries.

**It fails when:** `Length`; `Overflow`.

[Blood signature and buffer rules](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/linalg_small/inverse.blood).

### transpose

**In plain words:** The transpose.

**Call:** `transpose(a, rows, columns, out)`

**Result and input shape:** a has rows*columns i64 entries. rows and columns are counts. out holds the transposed matrix, row by row, with columns rows and rows columns.

**Inputs:** `out`: at least `rows * columns` `i64` items.

**It fails when:** `Length`.

[Blood signature and buffer rules](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/linalg_small/inverse.blood).

### multiply

**In plain words:** The product of an `r` by `k` and a `k` by `c` matrix, in `i128`.

**Call:** `multiply(a, b, shape, out)`

**Result and input shape:** shape is (r, k, c). a has r*k i64 entries and b has k*c i64 entries. out holds the r*c product as Words, row by row.

**Inputs:** `out`: at least `r * c` `Word` items.

**It fails when:** `Length`; `Overflow`.

[Blood signature and buffer rules](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/linalg_small/inverse.blood).

### identity

**In plain words:** The identity matrix.

**Call:** `identity(n, out)`

**Result and input shape:** n is the square size. Zero is allowed. The first n*n items of out hold the identity matrix.

**Inputs:** `out`: at least `n * n` `i64` items.

**It fails when:** `Length`.

[Blood signature and buffer rules](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/linalg_small/inverse.blood).

### is_symmetric

**In plain words:** Whether a square matrix equals its transpose.

**Call:** `is_symmetric(a, n)`

**Result and input shape:** n is the square size. The return value is true exactly when each pair of entries mirrored across the diagonal is equal.

**Inputs:** `a`: `n * n` entries.

**It fails when:** `Length`.

[Blood signature and buffer rules](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/linalg_small/inverse.blood).

### is_positive_definite_exact

**In plain words:** Whether a matrix is symmetric positive definite, with no tolerance.

**Call:** `is_positive_definite_exact(a, n, work)`

**Result and input shape:** a has n*n i64 entries and n is above 0. The return value is true exactly when the matrix is symmetric positive definite.

**Inputs:** `work`: at least `n * n` `Fraction` items.

**It fails when:** `Length`; `InvalidInput` for `n = 0`; `Overflow`.

[Blood signature and buffer rules](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/linalg_small/inverse.blood).

### nullspace

**In plain words:** A basis of the null space, as fractions. Gives the nullity.

**Call:** `nullspace(a, rows, columns, work, out)`

**Result and input shape:** a has rows*columns i64 entries. The return value is nullity. out holds that many basis vectors, each with columns reduced fractions.

**Inputs:** `work`: at least `rows * columns` `Fraction` items. `out`: at least `nullity * columns` `Fraction` items, one vector after another.

**It fails when:** `Length`; `InvalidInput` for an empty matrix; `Overflow`.

[Blood signature and buffer rules](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/linalg_small/spaces.blood).

### nullspace_integer

**In plain words:** The null space basis with whole numbers.

**Call:** `nullspace_integer(a, rows, columns, work, out)`

**Result and input shape:** a has rows*columns i64 entries. work needs rows*columns Fraction items. The return value is nullity. out holds a primitive integer basis, each vector with columns Words.

**Inputs:** `out`: at least `nullity * columns` `Word` items.

**It fails when:** As `nullspace`.

[Blood signature and buffer rules](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/linalg_small/spaces.blood).

### column_space

**In plain words:** A basis of the column space: the pivot columns of `a`. Gives the rank.

**Call:** `column_space(a, rows, columns, work, out)`

**Result and input shape:** a has rows*columns i64 entries. work needs rows*columns Fraction items. The return value is rank. out holds rank independent columns of the original matrix, one vector after another.

**Inputs:** `out`: at least `rank * rows` `i64` items.

**It fails when:** As `nullspace`.

[Blood signature and buffer rules](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/linalg_small/spaces.blood).

### row_space

**In plain words:** A basis of the row space: the non-zero rows of the reduced form. Gives the rank.

**Call:** `row_space(a, rows, columns, work, out)`

**Result and input shape:** a has rows*columns i64 entries. work needs rows*columns Fraction items. The return value is rank. out holds rank basis rows as reduced fractions.

**Inputs:** `out`: at least `rank * columns` `Fraction` items.

**It fails when:** As `nullspace`.

[Blood signature and buffer rules](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/linalg_small/spaces.blood).

### rank_nullity

**In plain words:** The rank and the nullity.

**Call:** `rank_nullity(a, rows, columns, work)`

**Result and input shape:** a has rows*columns i64 entries. The return value is the pair (rank, nullity), whose sum is columns.

**Inputs:** `work`: at least `rows * columns` `Word` items.

**It fails when:** As `rank`.

[Blood signature and buffer rules](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/linalg_small/spaces.blood).

### solve_general

**In plain words:** The general solution of `A x = b`: a particular solution (free unknowns 0) and a null space basis, or `Inconsistent`.

**Call:** `solve_general(a, rows, columns, b, work, particular, out)`

**Result and input shape:** a has rows*columns i64 entries and b has rows i64 entries. The return value is GeneralSolution.Inconsistent or GeneralSolution.Solution { nullity }. A solution writes one particular vector of columns fractions and nullity basis vectors to out.

**Inputs:** `work`: at least `rows * (columns + 1)` `Fraction` items. `particular`: `columns` items. `out`: `nullity * columns` items.

**It fails when:** `Length`; `InvalidInput` for an empty matrix; `Overflow`.

[Blood signature and buffer rules](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/linalg_small/spaces.blood).

### least_squares_exact

**In plain words:** The exact least-squares solution from the normal equations `A'A x = A'b`.

**Call:** `least_squares_exact(a, rows, columns, b, gram, work, out)`

**Result and input shape:** a has rows*columns i64 entries and b has rows i64 entries. rows must be at least columns, and columns must be above 0. out holds columns exact fractions that minimize the squared residual. Dependent columns fail with RankDeficient.

**Inputs:** `gram`: at least `columns * columns + columns` `i64` items. `work`: at least `columns * (columns + 2)` `Word` items. `out`: `columns` `Fraction` items.

**It fails when:** `Length`; `InvalidInput`; `RankDeficient`; `Overflow`.

[Blood signature and buffer rules](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/linalg_small/spaces.blood).

### residual_exact

**In plain words:** The residual `b - A x` and its squared norm.

**Call:** `residual_exact(a, rows, columns, b, x, out)`

**Result and input shape:** a has rows*columns i64 entries, b has rows i64 entries, and x has columns Fractions. out holds b-A*x as rows fractions. The return value is its squared norm as a reduced Fraction.

**Inputs:** `out`: at least `rows` `Fraction` items.

**It fails when:** `Length`; `Overflow`.

[Blood signature and buffer rules](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/linalg_small/spaces.blood).

### projection_matrix

**In plain words:** The projection matrix `A (A'A)^-1 A'`.

**Call:** `projection_matrix(a, rows, columns, gram, work, out)`

**Result and input shape:** a has rows*columns i64 entries. rows must be at least columns, and columns must be above 0. out holds the rows*rows orthogonal projection onto the column space as fractions. Dependent columns fail with RankDeficient.

**Inputs:** `gram`: `columns * columns` `i64` items. `work`: at least `3 * columns * columns + rows * columns` `Fraction` items. `out`: `rows * rows` items.

**It fails when:** `Length`; `InvalidInput`; `RankDeficient`; `Overflow`.

[Blood signature and buffer rules](https://github.com/ricemath/ricemath-linalg-small/blob/main/blood/linalg_small/spaces.blood).

## Text adapters

Each buffer length below must be at most 512 items. A larger length gives `InvalidBuffer`.
The function name selects one of the operations below. Use only a listed name and supply each descriptor field.
An API failure gives its error variant name, such as `Length`, rather than its full message.
Fraction lists use `numerator/denominator`. Lists have commas between entries.
No adapter links a foreign library or stores a table of expected answers.

- `replay_value(name, n, a, b, w, o)`: `determinant`, `solve`, `adjugate`, or `characteristic_polynomial`. `w` and `o` are work and output lengths. `b` is the right-hand side for `solve`, otherwise empty. A solve returns `denominator;numerators`.
- `replay_echelon(name, rows, a, columns, w, o)`: `rank` or `rref`. Rank gives a decimal count. RREF gives `rank;fractions`.
- `replay_inverse(name, n, a, b, w, o)`: the functions from `inverse` to `is_positive_definite_exact`. For `matrix_power`, `b[0]` is the signed power. For `inverse_with_determinant`, `b[0]` is determinant work length. For `transpose`, it is columns. For `multiply`, `n` is rows and `b` starts with inner dimension and columns, followed by the right matrix. Other calls ignore `b`. See the source for the text encoding of each result.
- `replay_spaces(name, rows, a, columns, w, o)`: `nullspace`, `nullspace_integer`, `column_space`, or `row_space`. It returns `count;entries`.
- `replay_spaces_rest(name, rows, a, columns, b, pairs, g, p, w, o)`: `rank_nullity`, `solve_general`, `least_squares_exact`, `residual_exact`, or `projection_matrix`. `g` is Gram buffer length and `p` is particular-solution length. `pairs` encodes `x` as adjacent signed numerator and denominator entries for residuals. It returns the exact values as text. See the source for the result fields.
- `replay_errors()`: returns display examples for all six error variants as text rows.

## Not available

Not in this language: `_ratio`, `_i64`, `_u`, `_propagate` (these number forms need the shared number types as a Blood package).

All current public Rust functions have a native Blood twin.
No function currently has a `// Not ported:` entry.
The shared number forms are not part of this native package.

Compiler workarounds and the form for reports are in [COMPILER-BUGS.md](COMPILER-BUGS.md); no fault is confirmed there.

## Source

The [Blood source folder](https://github.com/ricemath/ricemath-linalg-small/tree/main/blood)
contains the library, tests, comparison program, and example.

## Release notes

- Version 0.1.0: native exact matrix functions, a tested user example, and public-name coverage checks.

The [change log](https://github.com/ricemath/ricemath-linalg-small/blob/main/CHANGELOG.md) lists changes across languages.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
