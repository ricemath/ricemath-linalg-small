//! Daily work 1: the mesh currents of a circuit with two loops, as exact fractions.
//!
//! Loop 1 has 6 ohm and a 10 volt source. Loop 2 has 8 ohm and a 6 volt source. The two loops
//! share 2 ohm. Usage: `cargo run --example daily_circuit_currents`.

use ricemath_linalg_small::solve::solve;
use std::io::Write as _;

fn main() -> Result<(), String> {
    // Row 1: 6 I1 - 2 I2 = 10 (volt). Row 2: -2 I1 + 8 I2 = 6 (volt). Entries in ohm.
    let resistance = [6, -2, -2, 8];
    let volts = [10, 6];
    let mut work = [0; 6];
    let mut amps = [0; 2];
    let denominator = solve(&resistance, 2, &volts, &mut work, &mut amps)
        .map_err(|error| format!("{error:?}"))?;
    let mut out = std::io::stdout();
    writeln!(out, "I1 = {}/{} ampere", amps[0], denominator).map_err(|e| e.to_string())?;
    writeln!(out, "I2 = {}/{} ampere", amps[1], denominator).map_err(|e| e.to_string())
}
