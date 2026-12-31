//! Guide: count the independent rows of a matrix. Usage: `cargo run --example guide_rank`.

use ricemath_linalg_small::echelon::rank;

fn main() -> Result<(), String> {
    // 3 rows, 3 columns. Row 3 is 2 times row 2 minus row 1, so it adds nothing new.
    let a = [1, 2, 3, 4, 5, 6, 7, 8, 9];
    let mut work = [0; 9];
    let r = rank(&a, 3, 3, &mut work).map_err(|e| format!("{e}"))?;
    println!("rank = {r}");
    Ok(())
}
