# ricemath-linalg-small

**Languages:** [Rust](https://github.com/ricemath/ricemath-linalg-small/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-linalg-small/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-linalg-small/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-linalg-small/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-linalg-small/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-linalg-small/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-linalg-small/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-linalg-small/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-linalg-small/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-linalg-small/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-linalg-small/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-linalg-small/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-linalg-small/blob/main/vb/README.md)

This library does exact arithmetic on small tables of whole numbers, called [matrices](https://en.wikipedia.org/wiki/Matrix_(mathematics)). It gives exact answers: it never rounds, it needs no heap memory, and it works in `no_std` code.

**What you can do with it:**

- Find the [determinant](https://en.wikipedia.org/wiki/Determinant) of a square matrix: [determinant](docs/pages/functions.md#determinant).
- Solve a [system of linear equations](https://en.wikipedia.org/wiki/System_of_linear_equations) and get each answer as a fraction over one common denominator: [solve](docs/pages/functions.md#solve).
- Find the [adjugate](https://en.wikipedia.org/wiki/Adjugate_matrix) of a matrix, even when the matrix has no inverse: [adjugate](docs/pages/functions.md#adjugate).
- Count the [linearly independent](https://en.wikipedia.org/wiki/Linear_independence) rows of a matrix, that is its [rank](https://en.wikipedia.org/wiki/Rank_(linear_algebra)): [rank](docs/pages/functions.md#rank).
- Reduce a matrix to its [reduced row echelon form](https://en.wikipedia.org/wiki/Row_echelon_form) with exact fractions: [rref](docs/pages/functions.md#rref).
- Get the coefficients of the [characteristic polynomial](https://en.wikipedia.org/wiki/Characteristic_polynomial) of a square matrix: [characteristic_polynomial](docs/pages/functions.md#characteristic_polynomial).

The [functions page](docs/pages/functions.md) explains each function in plain words, with words to know, a map of how the functions fit together and drawings.

## Number types

Each function `name` takes `f64`. `name_f32` takes `f32` and rounds once. `name_u` takes measured numbers. `name_ratio` takes integers and exact ratios. A ratio result is exact when the function has an exact formula; otherwise it is the `f64` result rounded once into a fraction. An integer that `f64` cannot hold, such as `9_007_199_254_740_993_i64`, is an error. For example, `determinant(&[2], 1, &mut [0])` returns `2`, `determinant_f32(&[2.0], 1, &mut [0.0])` returns `2.0`, and `determinant_ratio(&[2_i64], 1, &mut [0])` returns the exact fraction `2/1`. `determinant_u` accepts measured entries. See the [number forms list](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/number-forms.tsv).

## Number types

This crate works on integer matrices. Its public functions do not take `f64`, so they have no `_f32`, `_u` or `_ratio` forms. The `ExactNumber` input trait is available for exact-number helpers used by functions that accept real values. When such a function has an exact formula, its `name_ratio` result is exact; otherwise it rounds the ratio input once to `f64`. An integer that `f64` cannot hold is an error. For example, `9_007_199_254_740_992_i64.to_f64()` gives `Some(9_007_199_254_740_992.0)`, while `9_007_199_254_740_993_i64.to_f64()` gives `None`. The [number forms list](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/number-forms.tsv) records each function's forms.

## Install

```text
cargo add ricemath-linalg-small@0.1.0
```

For a system without the standard library, add this line to `Cargo.toml`:

```toml
ricemath-linalg-small = { version = "0.1.0", default-features = false }
```

The `std` feature enables standard-library support; the crate uses it by default.

If the registry does not have this version, build it from the source with `cargo build --release -p ricemath-linalg-small`.

## Quick start

```rust
use ricemath_linalg_small::determinant::determinant;

fn main() {
    let mut work = [0; 4];
    let value = determinant(&[3, 8, 4, 6], 2, &mut work);
    println!("{value:?}");
}
```

It prints:

```text
Ok(-14)
```

## Functions

Guides for common tasks, with an index: [docs/guide/index.md](docs/guide/index.md).

See [the functions page](docs/pages/functions.md) for each function in plain words.

- `determinant::determinant`
- `solve::solve`, `solve::adjugate`
- `echelon::rank`, `echelon::rref`, `echelon::Fraction` (the shared exact fraction type `num_core::Fraction` of `ricemath-core`; `Ratio` is a deprecated alias)
- `polynomial::characteristic_polynomial`
- `inverse::inverse`, `inverse_with_determinant`, `matrix_power`, `trace`, `transpose`, `multiply`, `identity`, `is_symmetric`, `is_positive_definite_exact`
- `spaces::nullspace`, `nullspace_integer`, `column_space`, `row_space`, `rank_nullity`, `solve_general`, `least_squares_exact`, `residual_exact`, `projection_matrix`

The [bibliography](docs/pages/bibliography.md) names the source of each function.

## Limits

The Hermite and Smith normal forms and the integer kernel are public in `ricemath-expmath`; a float determinant and solve are in `ricemath-finite-math`. They are not built again here. Numbers that need more than 128 bits give an overflow error; there is no big integer type.

## Licence

MIT OR Apache-2.0. See `PROVENANCE.md` for the sources.

The C99 library is in `capi/`. See [the C API](docs/c-api.md) for all six exports,
buffer sizes, errors and a complete build and link example.

The JavaScript and TypeScript package is in `wasm/js/`, as `@ricemath/linalg-small`.
See [the package guide](wasm/js/README.md) for setup, all six functions and errors.

- [Excel add-in](docs/excel.md)

The Python package is in `python/`, as `pyrmathlinalgsmall`.
See [the Python guide](python/README.md) for all six functions and errors.

The Java package is in `java/`, as `com.ricemath.linalgsmall`.
See [the Java guide](java/README.md) for setup, all six functions and errors.

A pure Go port of every function is in `go/` (package `linalgsmall`, standard library only); see [the Go guide](go/README.md).

- The MATLAB and Octave functions (`ricemath.linalgsmall`) call the C library through one MEX file; see [docs/matlab.md](docs/matlab.md).
- [Excel XLL](docs/excel-xll.md)

The Fortran module is in `fortran/`, as `ricemath_linalg_small`.
See [the Fortran guide](fortran/README.md) for all six functions and errors.

The COBOL binding is in `cobol/` (GnuCOBOL 3 or later, copybooks and `CALL`).
See [the COBOL guide](cobol/README.md) for all six functions and errors.

A native Ada 2022 port of every function is in `ada/` (crate `ricemath_linalg_small`); see [docs/ada.md](docs/ada.md).

The Perl dist is in `perl/`, as `Math::RiceMath::LinalgSmall`. See [docs/perl.md](docs/perl.md) for setup, all six functions and errors.

## Release notes

The [change log](https://github.com/ricemath/ricemath-linalg-small/blob/main/CHANGELOG.md) lists what is new in each version.

## Technical notes

**JavaScript and TypeScript.** The gate builds the wasm file and replays the fixtures under Node.

**Python.** The gate builds an offline wheel and replays the fixtures from that wheel.

**Java.** The gate needs JDK 22 or later (`javac`, `java`, and `javadoc`).
It compiles with all warnings as errors and replays the fixtures with four threads.

**Fortran.** The gate requires gfortran and fpm. It builds the module and replays the fixtures.

**COBOL.** The gate requires `cobc`. It builds the binding and replays the fixtures.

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
