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
        let text: Vec<String> = row
            .iter()
            .map(|f| format!("{}/{}", f.numer(), f.denom()))
            .collect();
        writeln!(out, "reduced row: {}", text.join(" ")).map_err(|e| e.to_string())?;
    }
    Ok(())
}
