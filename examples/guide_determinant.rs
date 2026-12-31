//! Guide: find the determinant of a square matrix. Usage: `cargo run --example guide_determinant`.

use ricemath_linalg_small::determinant::determinant;

fn main() -> Result<(), String> {
    // A 2 by 2 matrix in row order: 3 8 / 4 6. The entries have no unit.
    let mut work = [0; 4];
    let value = determinant(&[3, 8, 4, 6], 2, &mut work).map_err(|e| format!("{e}"))?;
    println!("determinant = {value}");
    Ok(())
}
