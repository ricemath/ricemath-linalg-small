# Count the independent rows of a matrix

Use `rank` to count how many rows of a table of whole numbers add new information. The rank is the number of independent rows. It is exact, and it is taken over the rational numbers.

## Example in Rust

Run it with `cargo run --example guide_rank`.

<!-- example: guide_rank -->

```rust
//! Guide: count the independent rows of a matrix. Usage: `cargo run --example guide_rank`.

use ricemath_linalg_small::echelon::rank;
use std::io::Write as _;

fn main() -> Result<(), String> {
    // 3 rows, 3 columns. Row 3 is 2 times row 2 minus row 1, so it adds nothing new.
    let mut work = [0; 9];
    let r = rank(&[1, 2, 3, 4, 5, 6, 7, 8, 9], 3, 3, &mut work).map_err(|e| format!("{e}"))?;
    writeln!(std::io::stdout(), "rank = {r}").map_err(|e| e.to_string())
}
```

Output:

```text
rank = 2
```

## The same call in Python

<!-- python-example: guide_rank -->

```python
from pyrmathlinalgsmall import rank

print(rank([1, 2, 3, 4, 5, 6, 7, 8, 9], rows=3, columns=3))
```

Output:

```text
2
```

## Inputs

| Name | Unit | Range | Outside the range |
|---|---|---|---|
| `a` | none | `rows * columns` entries in row order, each in signed 64 bits | wrong length: error `Length` |
| `rows`, `columns` | count | 0 or more; the product must not overflow `usize` | error `Overflow` |
| `work` | none | at least `rows * columns` items of `i128` | too short: error `Length` |

## Errors

- `Length`: `a` or `work` has the wrong size.
- `Overflow`: an exact middle value does not fit in `i128`.
- Python raises `LinalgError` for both.

## Pitfalls

- An empty matrix has rank 0.
- A rank below the number of rows means some rows are sums of others.
- No `f32`: a float table does not work. Scale to whole numbers; a rounded input can change the rank.
- The matrix can be non-square. For the reduced form itself use `rref`.

## Related

[solve](solve-a-system-of-linear-equations.md), [determinant](find-the-determinant.md), [functions page](../pages/functions.md#rank), `rref`, `rank_nullity`
