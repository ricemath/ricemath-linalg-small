//! Guide: find the characteristic polynomial. Usage: `cargo run --example guide_characteristic_polynomial`.

use ricemath_linalg_small::polynomial::characteristic_polynomial;

fn main() -> Result<(), String> {
    // A 2 by 2 matrix in row order: 2 1 / 1 2. The entries have no unit.
    let mut work = [0; 8];
    let mut coefficients = [0; 3];
    characteristic_polynomial(&[2, 1, 1, 2], 2, &mut work, &mut coefficients)
        .map_err(|e| format!("{e}"))?;
    println!("coefficients, highest power first: {coefficients:?}");
    Ok(())
}
