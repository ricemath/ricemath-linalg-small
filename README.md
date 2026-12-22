# ricemath-linalg-small

Exact linear algebra for small integer matrices: determinant, adjugate, characteristic polynomial, rank, reduced row echelon form and the solution of a linear system over one common denominator. no_std, no allocation, no rounding.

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
- `echelon::rank`, `echelon::rref`, `echelon::Ratio`
- `polynomial::characteristic_polynomial`

## Limits

The Hermite and Smith normal forms and the integer kernel are public in `ricemath-expmath`; a float determinant and solve are in `ricemath-finite-math`. They are not built again here. Numbers that need more than 128 bits give an overflow error; there is no big integer type.

## Licence

MIT OR Apache-2.0. See `PROVENANCE.md` for the sources.

The C99 library is in `capi/`. See [the C API](docs/c-api.md) for all six exports,
buffer sizes, errors and a complete build and link example.

The JavaScript and TypeScript package is in `wasm/js/`, as `@ricemath/linalg-small`.
See [the package guide](wasm/js/README.md) for setup, all six functions and errors.
The gate builds the wasm file and replays the fixtures under Node.

The Python package is in `python/`, as `pyrmathlinalgsmall`.
See [the Python guide](python/README.md) for all six functions and errors.
The gate builds an offline wheel and replays the fixtures from that wheel.
