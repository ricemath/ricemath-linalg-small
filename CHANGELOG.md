# Changelog

## Unreleased

- Seed: `determinant::determinant`, the error type, the fixtures and the gate.
- Added `solve::solve`, `solve::adjugate` and `Error::Singular`.
- Added `echelon::rank`, `echelon::rref` and reduced rational entries in `Ratio`.
- Added `polynomial::characteristic_polynomial` (Faddeev-LeVerrier, exact).

- Add the C99 library with six exports, a generated header and caller-owned buffers.
- Test the exports with fixtures, four threads and the complete C example.

- Add the wasm package with all six functions, exact bigint results and TypeScript types.
- Check its build, types, errors and generated fixtures in the gate.
