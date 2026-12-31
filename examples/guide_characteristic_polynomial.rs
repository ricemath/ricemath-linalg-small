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
