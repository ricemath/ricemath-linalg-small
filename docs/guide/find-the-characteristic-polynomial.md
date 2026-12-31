# Find the characteristic polynomial of a matrix

Use `characteristic_polynomial` to get the coefficients of `det(x*I - A)` for a square table of whole numbers. The roots of this polynomial are the eigenvalues of the matrix. This crate gives the coefficients and does not find the roots.

## Example in Rust

Run it with `cargo run --example guide_characteristic_polynomial`.

<!-- example: guide_characteristic_polynomial -->

```rust
//! Guide: find the characteristic polynomial. Usage: `cargo run --example guide_characteristic_polynomial`.

use ricemath_linalg_small::polynomial::characteristic_polynomial;
use std::io::Write as _;

fn main() -> Result<(), String> {
    // A 2 by 2 matrix in row order: 2 1 / 1 2. The entries have no unit.
    let mut work = [0; 8];
    let mut c = [0; 3];
    characteristic_polynomial(&[2, 1, 1, 2], 2, &mut work, &mut c).map_err(|e| format!("{e}"))?;
    writeln!(
        std::io::stdout(),
        "coefficients, highest power first: {c:?}"
    )
    .map_err(|e| e.to_string())
}
```

Output:

```text
coefficients, highest power first: [1, -4, 3]
```

## The same call in Python

<!-- python-example: guide_characteristic_polynomial -->

```python
from pyrmathlinalgsmall import characteristic_polynomial

print(characteristic_polynomial([2, 1, 1, 2], n=2))
```

Output:

```text
[1, -4, 3]
```

## Inputs

| Name | Unit | Range | Outside the range |
|---|---|---|---|
| `a` | none | `n * n` entries in row order, each in signed 64 bits | wrong length: error `Length` |
| `n` | count | 0 or more | `n * n` overflow: error `Overflow` |
| `work` | none | at least `2 * n * n` items of `i128` | too short: error `Length` |
| `out` | none | at least `n + 1` items of `i128` | too short: error `Length` |

## Errors

- `Length`: a slice has the wrong size.
- `Overflow`: a product, a sum or a coefficient does not fit in `i128`.
- Python raises `LinalgError` for both.

## Pitfalls

- The first coefficient is always 1 and the second is minus the trace. The last is `(-1)^n` times the determinant.
- The result is `x^2 - 4x + 3` for the example, so the eigenvalues are 1 and 3. Find the roots with another tool.
- No `f32`: the entries are `i64`.
- The empty matrix gives `[1]`.

## Related

[determinant](find-the-determinant.md), [functions page](../pages/functions.md#characteristic_polynomial)
