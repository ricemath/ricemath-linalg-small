# Solve a system of linear equations

Use `solve` to find the unknowns of `A x = b` when `A` is a square table of whole numbers. The answer is exact: each unknown is a numerator over one common denominator (a fraction). It never rounds.

## Example in Rust

Run it with `cargo run --example guide_solve`.

<!-- example: guide_solve -->

```rust
//! Guide: solve a system of linear equations. Usage: `cargo run --example guide_solve`.

use ricemath_linalg_small::solve::solve;
use std::io::Write as _;

fn main() -> Result<(), String> {
    // 3 x + 8 y = -14 and 4 x + 6 y = 3. The entries have no unit.
    let mut work = [0; 6];
    let mut answer = [0; 2];
    let den =
        solve(&[3, 8, 4, 6], 2, &[-14, 3], &mut work, &mut answer).map_err(|e| format!("{e}"))?;
    let mut out = std::io::stdout();
    for (name, top) in ["x", "y"].iter().zip(answer) {
        writeln!(out, "{name} = {top}/{den}").map_err(|e| e.to_string())?;
    }
    Ok(())
}
```

Output:

```text
x = 108/14
y = -65/14
```

## The same call in Python

<!-- python-example: guide_solve -->

```python
from pyrmathlinalgsmall import solve

# 3 x + 8 y = -14 and 4 x + 6 y = 3
print(*solve([3, 8, 4, 6], n=2, b=[-14, 3]))
```

Output:

```text
54/7 -65/14
```

## Inputs

| Name | Unit | Range | Outside the range |
|---|---|---|---|
| `a` | none | `n * n` entries in row order, each in signed 64 bits | wrong length: error `Length` |
| `n` | count | 1 or more; `n * n` must not overflow `usize` | error `Length` or `Overflow` |
| `b` | none | `n` entries in signed 64 bits | wrong length: error `Length` |
| `work` | none | at least `n * (n + 1)` items of `i128` | too short: error `Length` |
| `out` | none | at least `n` items of `i128` | too short: error `Length` |

## Errors

- `Singular`: the determinant of `a` is 0, so there is no single answer. Use `solve_general` to get a family of answers or to learn that none exists.
- `Overflow`: an exact middle value does not fit in `i128`. Use smaller entries.
- `Length`: a slice has the wrong size. The error names the slice, the size it needs and the size it got.
- Python raises `LinalgError` for all of these.

## Pitfalls

- Unit: the library has no unit. Use one unit for all entries of one row, for example ohm for `a` and volt for `b`.
- No `f32` or `f64`: the entries are `i64`. Scale a decimal such as 0.25 to a whole number first (multiply the whole row by 4).
- The denominator is above 0 and shares no factor with the numerators. Do not divide `out` as integers; keep each unknown as `out[i]/den`.
- `n = 1` works. A system that is not square needs `solve_general`.

## Related

[determinant](find-the-determinant.md), [inverse](invert-a-matrix.md), [rank](count-independent-rows.md), [functions page](../pages/functions.md#solve), `solve_general`
