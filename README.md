# ricemath-linalg-small

Languages: [Rust](docs/pages/functions.md) | [C](docs/c-api.md) | [JavaScript and TypeScript](wasm/js/README.md) | [Python](python/README.md) | [R](r/README.md) | [Java](java/README.md) | [C# and .NET](csharp/README.md) | [COBOL](cobol/README.md)

This library does exact arithmetic on small tables of whole numbers, called [matrices](https://en.wikipedia.org/wiki/Matrix_(mathematics)). It gives exact answers: it never rounds, it needs no heap memory, and it works in `no_std` code.

**What you can do with it:**

- Find the [determinant](https://en.wikipedia.org/wiki/Determinant) of a square matrix: [determinant](docs/pages/functions.md#determinant).
- Solve a [system of linear equations](https://en.wikipedia.org/wiki/System_of_linear_equations) and get each answer as a fraction over one common denominator: [solve](docs/pages/functions.md#solve).
- Find the [adjugate](https://en.wikipedia.org/wiki/Adjugate_matrix) of a matrix, even when the matrix has no inverse: [adjugate](docs/pages/functions.md#adjugate).
- Count the [linearly independent](https://en.wikipedia.org/wiki/Linear_independence) rows of a matrix, that is its [rank](https://en.wikipedia.org/wiki/Rank_(linear_algebra)): [rank](docs/pages/functions.md#rank).
- Reduce a matrix to its [reduced row echelon form](https://en.wikipedia.org/wiki/Row_echelon_form) with exact fractions: [rref](docs/pages/functions.md#rref).
- Get the coefficients of the [characteristic polynomial](https://en.wikipedia.org/wiki/Characteristic_polynomial) of a square matrix: [characteristic_polynomial](docs/pages/functions.md#characteristic_polynomial).

The [functions page](docs/pages/functions.md) explains each function in plain words, with words to know, a map of how the functions fit together and drawings.

## Status

Started. Nothing is published. `PLAN.md` lists the functions that follow.

## Example

```rust
use ricemath_linalg_small::determinant::determinant;
let mut work = [0; 4];
assert_eq!(determinant(&[3, 8, 4, 6], 2, &mut work), Ok(-14));
```

## Functions

- `determinant::determinant`
- `solve::solve`, `solve::adjugate`
- `echelon::rank`, `echelon::rref`, `echelon::Fraction` (the shared exact fraction type `num_core::Fraction` of `ricemath-core`; `Ratio` is a deprecated alias)
- `polynomial::characteristic_polynomial`
- `inverse::inverse`, `inverse_with_determinant`, `matrix_power`, `trace`, `transpose`, `multiply`, `identity`, `is_symmetric`, `is_positive_definite_exact`
- `spaces::nullspace`, `nullspace_integer`, `column_space`, `row_space`, `rank_nullity`, `solve_general`, `least_squares_exact`, `residual_exact`, `projection_matrix`

Sources: 19 of 24 public functions have a complete source entry; see [the bibliography](docs/pages/bibliography.md).

## Limits

The Hermite and Smith normal forms and the integer kernel are public in `ricemath-expmath`; a float determinant and solve are in `ricemath-finite-math`. They are not built again here. Numbers that need more than 128 bits give an overflow error; there is no big integer type.

## Licence

MIT OR Apache-2.0. See `PROVENANCE.md` for the sources.

The C99 library is in `capi/`. See [the C API](docs/c-api.md) for all six exports,
buffer sizes, errors and a complete build and link example.

The JavaScript and TypeScript package is in `wasm/js/`, as `@ricemath/linalg-small`.
See [the package guide](wasm/js/README.md) for setup, all six functions and errors.
The gate builds the wasm file and replays the fixtures under Node.

- [Excel add-in](docs/excel.md)

The Python package is in `python/`, as `pyrmathlinalgsmall`.
See [the Python guide](python/README.md) for all six functions and errors.
The gate builds an offline wheel and replays the fixtures from that wheel.

The Java package is in `java/`, as `com.ricemath.linalgsmall`.
See [the Java guide](java/README.md) for setup, all six functions and errors.
The gate needs JDK 22 or later (`javac`, `java`, and `javadoc`).
It compiles with all warnings as errors and replays the fixtures with four threads.

A pure Go port of every function is in `go/` (package `linalgsmall`, standard library only); see [docs/go.md](docs/go.md).

- The MATLAB and Octave functions (`ricemath.linalgsmall`) call the C library through one MEX file; see [docs/matlab.md](docs/matlab.md).
- [Excel XLL](docs/excel-xll.md)

The Fortran module is in `fortran/`, as `ricemath_linalg_small`.
See [the Fortran guide](fortran/README.md) for all six functions and errors.
The gate requires gfortran and fpm. It builds the module and replays the fixtures.

The COBOL binding is in `cobol/` (GnuCOBOL 3 or later, copybooks and `CALL`).
See [the COBOL guide](cobol/README.md) for all six functions and errors.
The gate requires `cobc`. It builds the binding and replays the fixtures.

A native Ada 2022 port of every function is in `ada/` (crate `ricemath_linalg_small`); see [docs/ada.md](docs/ada.md).

The Perl dist is in `perl/`, as `Math::RiceMath::LinalgSmall`. See [docs/perl.md](docs/perl.md) for setup, all six functions and errors.
