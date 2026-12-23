//! Prints the result of the Rust core for every row of `tests/fixtures/values.tsv`.
//!
//! Run from the repository root:
//! `cargo run --offline --locked --quiet -p ricemath-linalg-small-wasm --example fixture_results`
//!
//! The output has one `R` line per fixture row, then the line `END <number of R lines>`.
//! Fields of an `R` line are separated by tabs (eight fields):
//!
//! 1. `R`.
//! 2. The type: `f64`, `f32`, or `text` for a function with text or integers only.
//!    All functions of this library use integers, so each line has `text`.
//! 3. The function number: the position in the sorted list of function names of the
//!    fixture file, from 0.
//! 4. `name:case`. The fixture file has no case names, so the case is the line number
//!    of the fixture row (the first line is 1).
//! 5. The arguments, a list separated by commas.
//! 6. The results, a list separated by commas. The list is `-` after an error.
//! 7. The status: the C status number (0 is success).
//! 8. The detail field: the name of the field `argument` of the C detail, or `-`.
//!
//! Items of a list: a floating-point number is its bits as 16 (`f64`) or 8 (`f32`)
//! hexadecimal digits; an integer is `i` and its decimal digits; a text is `t` and its
//! UTF-8 bytes as hexadecimal digits; a complex number is two numbers. A slice argument
//! is `n` and its length, then its elements. An empty list is `-`.
//!
//! Results by function: `determinant` the value; `adjugate`, `characteristic_polynomial`
//! the output entries; `rank` the rank; `rref` the rank, then the numerator and the
//! denominator of each entry; `solve` the numerators, then the common denominator.
//!
//! Each result is compared with the fixture value (all values are exact integers, so the
//! tolerance is zero). The program ends with a failure status when one does not agree.

use core::str::FromStr;
use ricemath_linalg_small::{
    Error, Ratio,
    determinant::determinant,
    polynomial::characteristic_polynomial,
    rank, rref,
    solve::{adjugate, solve},
};
use std::collections::BTreeSet;
use std::io::Write as _;
use std::process::ExitCode;

/// Fixture rows that no public Rust function can run: exact `name:case`, with the reason.
pub(crate) const EXCEPTIONS: &[(&str, &str)] = &[];

/// The text of the fixture file.
const FIXTURES: &str = include_str!("../../tests/fixtures/values.tsv");

/// The text and the failures of one run.
#[derive(Debug)]
pub(crate) struct Report {
    /// The whole output.
    pub(crate) text: String,
    /// One message for each row that does not agree with its fixture value.
    pub(crate) failures: Vec<String>,
}

/// The arguments and the outcome of one call.
struct Ran {
    /// The arguments as list items.
    args: Vec<String>,
    /// The result values, or the error.
    outcome: Result<Vec<i128>, Error>,
    /// The number of leading result values that the fixture does not hold.
    skip: usize,
}

/// The items of a comma list.
fn ints<T: FromStr>(text: &str) -> Result<Vec<T>, String> {
    let items = text.split(',').filter(|t| !t.is_empty());
    items
        .map(|t| t.parse::<T>().map_err(|_| format!("bad integer {t:?}")))
        .collect()
}

/// One argument text.
fn arg<'a>(args: &[&'a str], at: usize) -> Result<&'a str, String> {
    args.get(at)
        .copied()
        .ok_or_else(|| format!("missing argument {at}"))
}

/// One size argument.
fn size(args: &[&str], at: usize) -> Result<usize, String> {
    arg(args, at)?
        .parse()
        .map_err(|_| format!("bad size in argument {at}"))
}

/// A product of sizes.
fn product(a: usize, b: usize) -> Result<usize, String> {
    a.checked_mul(b).ok_or_else(|| "size too large".to_owned())
}

/// The list items of a slice: `n`, its length, then its elements.
fn slice(items: &[i64]) -> Vec<String> {
    let mut out = vec![format!("n{}", items.len())];
    out.extend(items.iter().map(|x| format!("i{x}")));
    out
}

/// The shown arguments: a size, then slices.
fn shown(sizes: &[usize], slices: &[&[i64]]) -> Vec<String> {
    let mut out: Vec<String> = sizes.iter().map(|n| format!("i{n}")).collect();
    for s in slices {
        out.extend(slice(s));
    }
    out
}

/// A count as a result value.
fn widen(count: usize) -> i128 {
    i128::try_from(count).unwrap_or(-1)
}

/// Call `adjugate` or `characteristic_polynomial` on a square matrix.
fn square(function: &str, args: &[&str]) -> Result<Ran, String> {
    let n = size(args, 0)?;
    let a: Vec<i64> = ints(arg(args, 1)?)?;
    let cells = product(n, n)?;
    let outcome = if function == "adjugate" {
        let mut out = vec![0; cells];
        adjugate(&a, n, &mut vec![0; cells], &mut out).map(|()| out)
    } else {
        let mut out = vec![0; n.saturating_add(1)];
        let mut work = vec![0; product(2, cells)?];
        characteristic_polynomial(&a, n, &mut work, &mut out).map(|()| out)
    };
    Ok(Ran {
        args: shown(&[n], &[&a]),
        outcome,
        skip: 0,
    })
}

/// Call `rank` or `rref`.
fn echelon(function: &str, args: &[&str]) -> Result<Ran, String> {
    let (rows, columns) = (size(args, 0)?, size(args, 1)?);
    let a: Vec<i64> = ints(arg(args, 2)?)?;
    let shown = shown(&[rows, columns], &[&a]);
    if function == "rank" {
        let outcome = rank(&a, rows, columns, &mut vec![0; a.len()]).map(|r| vec![widen(r)]);
        return Ok(Ran {
            args: shown,
            outcome,
            skip: 0,
        });
    }
    let one = Ratio {
        numerator: 0,
        denominator: 1,
    };
    let mut out = vec![one; a.len()];
    let outcome = rref(&a, rows, columns, &mut out).map(|r| {
        let mut values = vec![widen(r)];
        for x in &out {
            values.push(x.numerator);
            values.push(x.denominator);
        }
        values
    });
    Ok(Ran {
        args: shown,
        outcome,
        skip: 1,
    })
}

/// Call the public function of a row.
fn run(function: &str, args: &[&str]) -> Result<Ran, String> {
    match function {
        "determinant" => {
            let n = size(args, 0)?;
            let a: Vec<i64> = ints(arg(args, 1)?)?;
            let mut work = vec![0; product(n, n)?];
            let outcome = determinant(&a, n, &mut work).map(|v| vec![v]);
            Ok(Ran {
                args: shown(&[n], &[&a]),
                outcome,
                skip: 0,
            })
        }
        "adjugate" | "characteristic_polynomial" => square(function, args),
        "rank" | "rref" => echelon(function, args),
        "solve" => {
            let n = size(args, 0)?;
            let a: Vec<i64> = ints(arg(args, 1)?)?;
            let b: Vec<i64> = ints(arg(args, 2)?)?;
            let mut work = vec![0; product(n, n.saturating_add(1))?];
            let mut out = vec![0; n];
            let outcome = solve(&a, n, &b, &mut work, &mut out).map(|den| {
                out.push(den);
                out
            });
            Ok(Ran {
                args: shown(&[n], &[&a, &b]),
                outcome,
                skip: 0,
            })
        }
        _ => Err(format!("no public function {function}")),
    }
}

/// The values of a fixture value text. A ratio gives its numerator and its denominator.
fn expected(function: &str, value: &str) -> Result<Vec<i128>, String> {
    let mut out = Vec::new();
    for t in value.split(',').filter(|t| !t.is_empty()) {
        if function == "rref" {
            let (n, d) = t.split_once('/').unwrap_or((t, "1"));
            out.extend(ints::<i128>(n)?);
            out.extend(ints::<i128>(d)?);
        } else {
            out.extend(ints::<i128>(t)?);
        }
    }
    Ok(out)
}

/// The C status number and the detail argument of an error.
fn fault(error: &Error) -> (i32, &'static str) {
    match *error {
        Error::InvalidInput { name, .. } => (1, name),
        Error::Length { name, .. } => (2, name),
        Error::Overflow { function } => (3, function),
        Error::Singular => (1, "a"),
        _ => (5, ""),
    }
}

/// A list, or `-` when it is empty.
fn list(items: &[String]) -> String {
    if items.is_empty() {
        "-".to_owned()
    } else {
        items.join(",")
    }
}

/// Compare the outcome of a row with its fixture columns.
fn agrees(function: &str, ran: &Ran, error: &str, value: &str) -> Result<bool, String> {
    Ok(match (&ran.outcome, error) {
        (Ok(values), "") => values.get(ran.skip..) == Some(expected(function, value)?.as_slice()),
        (Err(Error::Overflow { .. }), "overflow") | (Err(Error::Singular), "singular") => true,
        _ => false,
    })
}

/// One fixture row: its `R` line and whether it agrees.
fn line(number: usize, function_number: usize, row: &[&str]) -> Result<(String, bool), String> {
    let function = arg(row, 0)?;
    let args: Vec<&str> = arg(row, 1)?.split(';').collect();
    let ran = run(function, &args)?;
    let good = agrees(function, &ran, arg(row, 2)?, arg(row, 3)?)?;
    let (status, detail, results) = match &ran.outcome {
        Ok(values) => {
            let items: Vec<String> = values.iter().map(|v| format!("i{v}")).collect();
            (0, "", list(&items))
        }
        Err(e) => {
            let (status, detail) = fault(e);
            (status, detail, "-".to_owned())
        }
    };
    let detail = if detail.is_empty() { "-" } else { detail };
    let text = format!(
        "R\ttext\t{function_number}\t{function}:{number}\t{}\t{results}\t{status}\t{detail}\n",
        list(&ran.args)
    );
    Ok((text, good))
}

/// Run every fixture row.
pub(crate) fn report() -> Report {
    let rows: Vec<(usize, Vec<&str>)> = FIXTURES
        .lines()
        .enumerate()
        .skip(2)
        .filter(|(_, l)| !l.is_empty())
        .map(|(i, l)| (i + 1, l.split('\t').collect()))
        .collect();
    let names: BTreeSet<&str> = rows
        .iter()
        .filter_map(|(_, r)| r.first().copied())
        .collect();
    let mut text = String::new();
    let mut failures = Vec::new();
    let mut count = 0_usize;
    for (number, row) in &rows {
        let name = row.first().copied().unwrap_or("");
        let position = names.iter().position(|n| *n == name).unwrap_or(0);
        match line(*number, position, row) {
            Ok((l, good)) => {
                text.push_str(&l);
                count += 1;
                if !good {
                    failures.push(format!(
                        "{name}:{number}: the result differs from the fixture"
                    ));
                }
            }
            Err(why) => {
                let exact = format!("{name}:{number}");
                if !EXCEPTIONS.iter().any(|(e, _)| *e == exact) {
                    failures.push(format!("{exact}: {why}"));
                }
            }
        }
    }
    text.push_str(&["END ", &count.to_string(), "\n"].concat());
    Report { text, failures }
}

/// Print the results. The status is a failure when a row does not agree.
pub(crate) fn main() -> ExitCode {
    let report = report();
    let mut out = std::io::stdout().lock();
    if out.write_all(report.text.as_bytes()).is_err() {
        return ExitCode::FAILURE;
    }
    if report.failures.is_empty() {
        return ExitCode::SUCCESS;
    }
    let mut err = std::io::stderr().lock();
    for f in &report.failures {
        if writeln!(err, "{f}").is_err() {
            break;
        }
    }
    ExitCode::FAILURE
}
