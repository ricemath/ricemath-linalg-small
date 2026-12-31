//! Guide: invert a matrix with exact fractions. Usage: `cargo run --example guide_inverse`.

use ricemath_linalg_small::{Fraction, inverse::inverse};

fn main() -> Result<(), String> {
    // A 2 by 2 matrix in row order: 2 1 / 5 3. The entries have no unit.
    let mut work = [Fraction::ZERO; 8];
    let mut out = [Fraction::ZERO; 4];
    inverse(&[2, 1, 5, 3], 2, &mut work, &mut out).map_err(|e| format!("{e}"))?;
    for row in out.chunks(2) {
        println!("{}/{} {}/{}", row[0].numer(), row[0].denom(), row[1].numer(), row[1].denom());
    }
    Ok(())
}
