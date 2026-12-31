# Find the determinant of a square matrix

Use `determinant` to get the single number that tells if a square table of whole numbers can be inverted. A result of 0 means the matrix is singular. The result is exact, as an `i128`.

## Example in Rust

Run it with `cargo run --example guide_determinant`.

<!-- example: guide_determinant -->

```rust
//! Guide: find the determinant of a square matrix. Usage: `cargo run --example guide_determinant`.

use ricemath_linalg_small::determinant::determinant;
use std::io::Write as _;

fn main() -> Result<(), String> {
    // A 2 by 2 matrix in row order: 3 8 / 4 6. The entries have no unit.
    let mut work = [0; 4];
    let value = determinant(&[3, 8, 4, 6], 2, &mut work).map_err(|e| format!("{e}"))?;
    writeln!(std::io::stdout(), "determinant = {value}").map_err(|e| e.to_string())
}
```

Output:

```text
determinant = -14
```

## The same call in Python

<!-- python-example: guide_determinant -->

```python
from pyrmathlinalgsmall import determinant

print(determinant([3, 8, 4, 6], n=2))
```

Output:

```text
-14
```

## Inputs

| Name | Unit | Range | Outside the range |
|---|---|---|---|
| `a` | none | `n * n` entries in row order, each in signed 64 bits | wrong length: error `Length` |
| `n` | count | 0 or more; `n * n` must not overflow `usize` | error `Overflow` |
| `work` | none | at least `n * n` items of `i128` | too short: error `Length` |

## Errors

- `Length`: `a` has not `n * n` items, or `work` is too short.
- `Overflow`: a minor, or the exact quotient of a step, does not fit in `i128`.
- Python raises `LinalgError` for both.

## Pitfalls

- The determinant of the empty matrix (`n = 0`) is 1.
- No `f32`: there is no float input. A decimal must become a whole number first.
- A result of 0 is not an error. `solve` and `inverse` give `Singular` for such a matrix.
- Row order: entry `(i, j)` is `a[i * n + j]`.

## Related

[solve](solve-a-system-of-linear-equations.md), [inverse](invert-a-matrix.md), [characteristic polynomial](find-the-characteristic-polynomial.md), [functions page](../pages/functions.md#determinant)
