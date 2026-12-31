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
