# Examples from daily work

**Languages:** [Rust](https://github.com/ricemath/ricemath-linalg-small/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-linalg-small/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-linalg-small/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-linalg-small/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-linalg-small/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-linalg-small/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-linalg-small/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-linalg-small/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-linalg-small/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-linalg-small/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-linalg-small/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-linalg-small/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-linalg-small/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-linalg-small/blob/main/vb/README.md)

Each example here is a complete program in the folder `examples/`. The gate runs each one and compares its output with the text on this page.

## Currents in a circuit

Two loops share a 2 ohm resistor. Loop 1 has 6 ohm in all and a 10 volt source. Loop 2 has 8 ohm in all and a 6 volt source. You want the two currents in ampere, as exact fractions.

Run it with `cargo run --example daily_circuit_currents`.

```rust
//! Daily work 1: the mesh currents of a circuit with two loops, as exact fractions.
//!
//! Loop 1 has 6 ohm and a 10 volt source. Loop 2 has 8 ohm and a 6 volt source. The two loops
//! share 2 ohm. Usage: `cargo run --example daily_circuit_currents`.

use ricemath_linalg_small::solve::solve;
use std::io::Write as _;

fn main() -> Result<(), String> {
    // Row 1: 6 I1 - 2 I2 = 10 (volt). Row 2: -2 I1 + 8 I2 = 6 (volt). Entries in ohm.
    let resistance = [6, -2, -2, 8];
    let volts = [10, 6];
    let mut work = [0; 6];
    let mut amps = [0; 2];
    let denominator = solve(&resistance, 2, &volts, &mut work, &mut amps)
        .map_err(|error| format!("{error:?}"))?;
    let mut out = std::io::stdout();
    writeln!(out, "I1 = {}/{} ampere", amps[0], denominator).map_err(|e| e.to_string())?;
    writeln!(out, "I2 = {}/{} ampere", amps[1], denominator).map_err(|e| e.to_string())
}
```

Output:

<!-- example: daily_circuit_currents -->

```text
I1 = 23/11 ampere
I2 = 14/11 ampere
```

## Stability of a small control system

A system has three states. The matrix holds rates in 1/second. The roots of the characteristic polynomial tell if the system is stable. The program prints the polynomial and the determinant, which is the last coefficient with the sign changed.

Run it with `cargo run --example daily_system_stability`.

```rust
//! Daily work 2: the characteristic polynomial of a small control system.
//!
//! The matrix holds rates in 1/second. The roots of the polynomial are the eigenvalues; the
//! system is stable when all of them are below 0. Usage: `cargo run --example daily_system_stability`.

use ricemath_linalg_small::determinant::determinant;
use ricemath_linalg_small::polynomial::characteristic_polynomial;
use std::io::Write as _;

fn main() -> Result<(), String> {
    // Rates in 1/second, row by row.
    let rates = [-2, 1, 0, 0, -3, 1, 1, 0, -4];
    let mut work = [0; 18];
    let mut poly = [0; 4];
    characteristic_polynomial(&rates, 3, &mut work, &mut poly)
        .map_err(|error| format!("{error:?}"))?;
    let det = determinant(&rates, 3, &mut work).map_err(|error| format!("{error:?}"))?;
    let mut out = std::io::stdout();
    writeln!(
        out,
        "s^3 + ({}) s^2 + ({}) s + ({}) = 0, s in 1/second",
        poly[1], poly[2], poly[3]
    )
    .map_err(|e| e.to_string())?;
    writeln!(out, "determinant = {det} 1/second^3").map_err(|e| e.to_string())
}
```

Output:

<!-- example: daily_system_stability -->

```text
s^3 + (9) s^2 + (26) s + (23) = 0, s in 1/second
determinant = -23 1/second^3
```

## Is an ingredient list redundant?

Each row is one ingredient, with the grams of protein, fat, sugar and salt in 100 g. The third row is the sum of the first two. The rank is 2, so one ingredient adds nothing new. The reduced rows are exact fractions.

Run it with `cargo run --example daily_recipe_rank`.

```rust
//! Daily work 3: find out if one ingredient list is redundant.
//!
//! Each row is one ingredient and each column is the grams of protein, fat, sugar and salt
//! in 100 g. Usage: `cargo run --example daily_recipe_rank`.

use ricemath_linalg_small::echelon::{Fraction, rank, rref};
use std::io::Write as _;

fn main() -> Result<(), String> {
    // Grams per 100 g. Row 3 is row 1 plus row 2, so it adds nothing new.
    let grams = [10, 2, 0, 1, 4, 6, 8, 0, 14, 8, 8, 1];
    let mut work = [0; 12];
    let mut reduced = [Fraction::ZERO; 12];
    let independent = rank(&grams, 3, 4, &mut work).map_err(|error| format!("{error:?}"))?;
    rref(&grams, 3, 4, &mut reduced).map_err(|error| format!("{error:?}"))?;
    let mut out = std::io::stdout();
    writeln!(out, "independent ingredients: {independent} of 3").map_err(|e| e.to_string())?;
    for row in reduced.chunks(4) {
        let text: Vec<String> = row.iter().map(|f| format!("{}/{}", f.numer(), f.denom())).collect();
        writeln!(out, "reduced row: {}", text.join(" ")).map_err(|e| e.to_string())?;
    }
    Ok(())
}
```

Output:

<!-- example: daily_recipe_rank -->

```text
independent ingredients: 2 of 3
reduced row: 1/1 0/1 -4/13 3/26
reduced row: 0/1 1/1 20/13 -1/13
reduced row: 0/1 0/1 0/1 0/1
```

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-linalg-small/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
