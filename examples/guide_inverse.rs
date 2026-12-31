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
