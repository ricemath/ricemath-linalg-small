//! Guide: solve a system of linear equations. Usage: `cargo run --example guide_solve`.

use ricemath_linalg_small::solve::solve;

fn main() -> Result<(), String> {
    // 3 x + 8 y = -14 and 4 x + 6 y = 3. The entries have no unit.
    let a = [3, 8, 4, 6];
    let b = [-14, 3];
    let mut work = [0; 6];
    let mut out = [0; 2];
    let den = solve(&a, 2, &b, &mut work, &mut out).map_err(|e| format!("{e}"))?;
    println!("x = {}/{den}", out[0]);
    println!("y = {}/{den}", out[1]);
    Ok(())
}
