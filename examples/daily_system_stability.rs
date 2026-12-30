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
