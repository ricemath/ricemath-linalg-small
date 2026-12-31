//! Replays every fixture row against the crate and writes a JSON validation report.
//!
//! Usage: `cargo run --example validation_report [path]`. Without a path the report goes to
//! standard output. All results of this crate are exact, so each record has the type `exact`:
//! one difference ends the program with an error, and `worst` is 0.

#[path = "validation_report/fixtures.rs"]
mod fixtures;

use core::fmt::Write as _;
use ricemath_linalg_small::Error;
use ricemath_linalg_small::determinant::determinant;
use ricemath_linalg_small::echelon::{Fraction, rank, rref};
use ricemath_linalg_small::inverse::{inverse, is_positive_definite_exact};
use ricemath_linalg_small::polynomial::characteristic_polynomial;
use ricemath_linalg_small::solve::{adjugate, solve};
use ricemath_linalg_small::spaces::{
    least_squares_exact, nullspace_integer, rank_nullity, residual_exact,
};
use std::io::{self, Write as _};
use std::process::ExitCode;

/// The counts of one fixture function.
struct Record {
    /// The value of the column `function`.
    name: &'static str,
    /// All rows.
    rows: usize,
    /// Rows whose expected result is an error.
    error_rows: usize,
}

/// The integer or rational text in one fixture item.
fn ratio(text: &str) -> Result<Fraction, String> {
    let (n, d) = text.split_once('/').unwrap_or((text, "1"));
    let bad = || format!("bad number {text}");
    Fraction::new(n.parse().map_err(|_| bad())?, d.parse().map_err(|_| bad())?).ok_or_else(bad)
}

/// Parse one item.
fn num<T: core::str::FromStr>(text: &str) -> Result<T, String> {
    text.parse().map_err(|_| format!("bad number {text}"))
}

/// Compare one result with its expected value.
fn same<T: PartialEq + core::fmt::Debug>(got: &T, want: &T, what: &str) -> Result<(), String> {
    if got == want {
        Ok(())
    } else {
        Err(format!("{what}: got {got:?}, expected {want:?}"))
    }
}

/// Read one fixture argument or result field.
fn item<T>(items: &[T], index: usize) -> Result<&T, String> {
    items
        .get(index)
        .ok_or_else(|| format!("missing fixture field {index}"))
}

/// The fixture function that holds the rows of a report name.
fn fixture_name(name: &str) -> &str {
    match name {
        "least_squares_exact" | "residual_exact" => "least_squares",
        "is_positive_definite_exact" => "positive_definite",
        other => other,
    }
}

/// Replay one row of `spaces.tsv`.
fn check_space_row(name: &str, r: &fixtures::Row<'_>) -> Result<(), String> {
    let z = ratio("0")?;
    let tag = format!("{name} {:?}", r.args);
    let ratios = |t: &str| t.split(',').map(ratio).collect::<Result<Vec<_>, _>>();
    match name {
        "inverse" => {
            let n: usize = num(item(&r.args, 0)?)?;
            let a: Vec<i64> = fixtures::list(item(&r.args, 1)?)?;
            let mut out = vec![z; n * n];
            let got = inverse(&a, n, &mut vec![z; 2 * n * n], &mut out);
            if r.error == "Singular" {
                same(&got, &Err(Error::Singular), &tag)?;
            } else {
                same(&got, &Ok(()), &tag)?;
                same(&out, &ratios(r.value)?, &tag)?;
            }
        }
        "rank_nullity" => {
            let (m, c): (usize, usize) = (num(item(&r.args, 0)?)?, num(item(&r.args, 1)?)?);
            let a: Vec<i64> = fixtures::list(item(&r.args, 2)?)?;
            let got = rank_nullity(&a, m, c, &mut vec![0; m * c]);
            let want: Vec<usize> = fixtures::list(r.value)?;
            same(&got, &Ok((*item(&want, 0)?, *item(&want, 1)?)), &tag)?;
        }
        "nullspace_integer" => {
            let (m, c): (usize, usize) = (num(item(&r.args, 0)?)?, num(item(&r.args, 1)?)?);
            let a: Vec<i64> = fixtures::list(item(&r.args, 2)?)?;
            let mut out = vec![0_i128; c * c];
            let got = nullspace_integer(&a, m, c, &mut vec![z; m * c], &mut out);
            let want: Vec<i128> = fixtures::list(&r.value.replace('|', ","))?;
            same(&got, &Ok(want.len() / c), &tag)?;
            same(
                &out.get(..want.len())
                    .ok_or("fixture output is too short")?
                    .to_vec(),
                &want,
                &tag,
            )?;
        }
        "least_squares_exact" | "residual_exact" => {
            let (m, c): (usize, usize) = (num(item(&r.args, 0)?)?, num(item(&r.args, 1)?)?);
            let a: Vec<i64> = fixtures::list(item(&r.args, 2)?)?;
            let b: Vec<i64> = fixtures::list(item(&r.args, 3)?)?;
            let (mut g, mut w) = (vec![0; c * c + c], vec![0; c * (c + 2)]);
            let mut x = vec![z; c];
            let got = least_squares_exact(&a, m, c, &b, &mut g, &mut w, &mut x);
            if r.error == "RankDeficient" {
                same(&got, &Err(Error::RankDeficient), &tag)?;
            } else {
                same(&got, &Ok(()), &tag)?;
                let parts: Vec<&str> = r.value.split('|').collect();
                same(&x, &ratios(item(&parts, 0)?)?, &tag)?;
                let mut res = vec![z; m];
                let norm = residual_exact(&a, m, c, &b, &x, &mut res);
                same(&norm, &Ok(ratio(item(&parts, 2)?)?), &tag)?;
                same(&res, &ratios(item(&parts, 1)?)?, &tag)?;
            }
        }
        "is_positive_definite_exact" => {
            let n: usize = num(item(&r.args, 0)?)?;
            let a: Vec<i64> = fixtures::list(item(&r.args, 1)?)?;
            let got = is_positive_definite_exact(&a, n, &mut vec![z; n * n]);
            same(&got, &Ok(r.value == "true"), &tag)?;
        }
        _ => return Err(format!("no replay for {name}")),
    }
    Ok(())
}

/// Replay the rows of one function of `spaces.tsv`.
fn replay_spaces(name: &'static str) -> Result<Record, String> {
    let rows = fixtures::rows(
        fixture_name(name),
        include_str!("../tests/fixtures/spaces.tsv"),
    )?;
    if rows.is_empty() {
        return Err(format!("{name}: no fixture rows"));
    }
    let mut error_rows = 0;
    for r in &rows {
        if !r.error.is_empty() {
            error_rows += 1;
        }
        check_space_row(name, r)?;
    }
    Ok(Record {
        name,
        rows: rows.len(),
        error_rows,
    })
}

/// Replay one row.
fn check_row(name: &str, r: &fixtures::Row<'_>) -> Result<(), String> {
    let tag = format!("{name} {:?}", r.args);
    match name {
        "determinant" => {
            let n: usize = num(item(&r.args, 0)?)?;
            let a: Vec<i64> = fixtures::list(item(&r.args, 1)?)?;
            let got = determinant(&a, n, &mut vec![0; n * n]);
            if r.error == "overflow" {
                if !matches!(got, Err(Error::Overflow { .. })) {
                    return Err(format!("{tag}: expected overflow, got {got:?}"));
                }
            } else {
                same(&got, &Ok(num(r.value)?), &tag)?;
            }
        }
        "adjugate" => {
            let n: usize = num(item(&r.args, 0)?)?;
            let a: Vec<i64> = fixtures::list(item(&r.args, 1)?)?;
            let mut out = vec![0; n * n];
            same(
                &adjugate(&a, n, &mut vec![0; n * n], &mut out),
                &Ok(()),
                &tag,
            )?;
            same(&out, &fixtures::list::<i128>(r.value)?, &tag)?;
        }
        "characteristic_polynomial" => {
            let n: usize = num(item(&r.args, 0)?)?;
            let a: Vec<i64> = fixtures::list(item(&r.args, 1)?)?;
            let mut out = vec![0; n + 1];
            let got = characteristic_polynomial(&a, n, &mut vec![0; 2 * n * n], &mut out);
            same(&got, &Ok(()), &tag)?;
            same(&out, &fixtures::list::<i128>(r.value)?, &tag)?;
        }
        "rank" => {
            let (m, c): (usize, usize) = (num(item(&r.args, 0)?)?, num(item(&r.args, 1)?)?);
            let a: Vec<i64> = fixtures::list(item(&r.args, 2)?)?;
            let got = rank(&a, m, c, &mut vec![0; a.len()]);
            same(&got, &Ok(num(r.value)?), &tag)?;
        }
        "rref" => {
            let (m, c): (usize, usize) = (num(item(&r.args, 0)?)?, num(item(&r.args, 1)?)?);
            let a: Vec<i64> = fixtures::list(item(&r.args, 2)?)?;
            let mut out = vec![ratio("0")?; a.len()];
            let want = r
                .value
                .split(',')
                .map(ratio)
                .collect::<Result<Vec<_>, _>>()?;
            let want_rank = rank(&a, m, c, &mut vec![0; a.len()]);
            same(&rref(&a, m, c, &mut out), &want_rank, &tag)?;
            same(&out, &want, &tag)?;
        }
        "solve" => {
            let n: usize = num(item(&r.args, 0)?)?;
            let a: Vec<i64> = fixtures::list(item(&r.args, 1)?)?;
            let b: Vec<i64> = fixtures::list(item(&r.args, 2)?)?;
            let mut out = vec![7; n];
            let got = solve(&a, n, &b, &mut vec![0; n * (n + 1)], &mut out);
            if r.error == "singular" {
                same(&got, &Err(Error::Singular), &tag)?;
            } else {
                let mut want: Vec<i128> = fixtures::list(r.value)?;
                let den = want.pop().ok_or_else(|| format!("{tag}: empty value"))?;
                same(&got, &Ok(den), &tag)?;
                same(&out, &want, &tag)?;
            }
        }
        _ => return Err(format!("no replay for {name}")),
    }
    Ok(())
}

/// Replay the rows of one function.
fn replay(name: &'static str) -> Result<Record, String> {
    let rows = fixtures::rows(name, include_str!("../tests/fixtures/values.tsv"))?;
    let mut error_rows = 0;
    for r in &rows {
        if !r.scale.is_empty() {
            return Err(format!("{name}: a row has a scale; the type is not exact"));
        }
        if !r.error.is_empty() {
            error_rows += 1;
        }
        check_row(name, r)?;
    }
    Ok(Record {
        name,
        rows: rows.len(),
        error_rows,
    })
}

/// Build the report and write it.
fn run() -> Result<(), String> {
    let names = [
        "adjugate",
        "characteristic_polynomial",
        "determinant",
        "rank",
        "rref",
        "solve",
        "inverse",
        "is_positive_definite_exact",
        "least_squares_exact",
        "nullspace_integer",
        "rank_nullity",
        "residual_exact",
    ];
    let mut text = String::from("[\n");
    for (i, name) in names.iter().enumerate() {
        let r = if matches!(
            *name,
            "inverse"
                | "is_positive_definite_exact"
                | "least_squares_exact"
                | "nullspace_integer"
                | "rank_nullity"
                | "residual_exact"
        ) {
            replay_spaces(name)?
        } else {
            replay(name)?
        };
        let comma = if i + 1 == names.len() { "" } else { "," };
        writeln!(
            text,
            "  {{\"name\":\"{}\",\"type\":\"exact\",\"rows\":{},\"error_rows\":{},\"worst\":0}}{comma}",
            r.name, r.rows, r.error_rows
        )
        .map_err(|e| e.to_string())?;
    }
    text.push_str("]\n");
    if let Some(path) = std::env::args().nth(1) {
        std::fs::write(&path, text).map_err(|e| format!("{path}: {e}"))
    } else {
        io::stdout()
            .lock()
            .write_all(text.as_bytes())
            .map_err(|e| e.to_string())
    }
}

fn main() -> ExitCode {
    match run() {
        Ok(()) => ExitCode::SUCCESS,
        Err(message) => {
            let _ = writeln!(io::stderr().lock(), "validation_report: {message}");
            ExitCode::FAILURE
        }
    }
}
