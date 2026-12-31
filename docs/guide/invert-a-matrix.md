# Invert a matrix with exact fractions

Use `inverse` to get the inverse of a square table of whole numbers as exact fractions. Each entry of the result is a `Fraction`. A singular matrix has no inverse and gives an error.

## Example in Rust

Run it with `cargo run --example guide_inverse`.

<!-- example: guide_inverse -->

```rust
//! Guide: invert a matrix with exact fractions. Usage: `cargo run --example guide_inverse`.

use ricemath_linalg_small::{Fraction, inverse::inverse};
use std::io::Write as _;

fn main() -> Result<(), String> {
    // A 2 by 2 matrix in row order: 2 1 / 5 3. The entries have no unit.
    let mut work = [Fraction::ZERO; 8];
    let mut result = [Fraction::ZERO; 4];
    inverse(&[2, 1, 5, 3], 2, &mut work, &mut result).map_err(|e| format!("{e}"))?;
    let mut out = std::io::stdout();
    for row in result.chunks(2) {
        let text: Vec<String> = row
            .iter()
            .map(|f| format!("{}/{}", f.numer(), f.denom()))
            .collect();
        writeln!(out, "{}", text.join(" ")).map_err(|e| e.to_string())?;
    }
    Ok(())
}
```

Output:

```text
3/1 -1/1
-5/1 2/1
```

## The same call in Python

<!-- python-example: guide_inverse -->

```python
from pyrmathlinalgsmall import inverse

print(*inverse([2, 1, 5, 3], n=2))
```

Output:

```text
3 -1 -5 2
```

## Inputs

| Name | Unit | Range | Outside the range |
|---|---|---|---|
| `a` | none | `n * n` entries in row order, each in signed 64 bits | wrong length: error `Length` |
| `n` | count | 1 or more | `n = 0`: error `InvalidInput` |
| `work` | none | at least `2 * n * n` items of `Fraction` | too short: error `Length` |
| `out` | none | at least `n * n` items of `Fraction` | too short: error `Length` |

## Errors

- `Singular`: the determinant is 0. Use `adjugate` when you need the whole-number form of a singular matrix.
- `InvalidInput`: `n` is 0.
- `Length`: a slice has the wrong size.
- `Overflow`: a value does not fit in `i128`.
- Python raises `LinalgError` for all of these.

## Pitfalls

- The inverse of a whole-number matrix has fractions. Do not cast them to integers.
- No `f32`: the entries are `i64`.
- Check `determinant` first when you only need to know if the inverse exists.
- Order of the product: `A * inverse(A)` is the identity, and so is `inverse(A) * A`.

## Related

[determinant](find-the-determinant.md), [solve](solve-a-system-of-linear-equations.md), [functions page](../pages/functions.md), `inverse_with_determinant`, `adjugate`
