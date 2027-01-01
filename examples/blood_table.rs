//! Compute native Blood comparison rows from embedded inputs. No results are stored.
//! The final two input columns are lengths of zeroed scratch and output buffers.
//! For echelon rows, dimension is rows and the rhs column is the column count.
//! An rref result is rank followed by numerator/denominator entries, separated by a semicolon.
//! All ported functions use integers; none has a floating-point form.
use ricemath_linalg_small::Error;
use ricemath_linalg_small::determinant::determinant;
use ricemath_linalg_small::echelon::{Fraction, rank, rref};
use ricemath_linalg_small::inverse::{
    identity, inverse, inverse_with_determinant, is_positive_definite_exact, is_symmetric,
    matrix_power, multiply, trace, transpose,
};
use ricemath_linalg_small::polynomial::characteristic_polynomial;
use ricemath_linalg_small::solve::{adjugate, solve};
use ricemath_linalg_small::spaces::{
    GeneralSolution, column_space, least_squares_exact, nullspace, nullspace_integer,
    projection_matrix, rank_nullity, residual_exact, row_space, solve_general,
};
use std::io::{self, Write as _};

mod blood_table {
    include!("blood_table/cases.rs");
}

fn error_name(error: Error) -> &'static str {
    match error {
        Error::InvalidInput { .. } => "InvalidInput",
        Error::Length { .. } => "Length",
        Error::Overflow { .. } => "Overflow",
        Error::Singular => "Singular",
        Error::RankDeficient => "RankDeficient",
        Error::Write => "Write",
        _ => "Unknown",
    }
}

fn list<T: core::fmt::Display>(values: &[T]) -> String {
    values
        .iter()
        .map(ToString::to_string)
        .collect::<Vec<_>>()
        .join(",")
}

fn fractions(values: &[Fraction]) -> String {
    values
        .iter()
        .map(|x| format!("{}/{}", x.numer(), x.denom()))
        .collect::<Vec<_>>()
        .join(",")
}

fn spaces_row(fields: &[&str]) -> Result<String, Box<dyn core::error::Error>> {
    let [name, rows, matrix, cols, w, o] = fields else {
        return Err("invalid spaces input".into());
    };
    let n = rows.parse()?;
    let a = matrix
        .split(',')
        .filter(|v| !v.is_empty())
        .map(str::parse)
        .collect::<Result<Vec<i64>, _>>()?;
    let columns = cols.parse()?;
    let mut fw = vec![Fraction::ZERO; w.parse()?];
    let mut fo = vec![Fraction::ZERO; o.parse()?];
    let result = match *name {
        "nullspace" => {
            nullspace(&a, n, columns, &mut fw, &mut fo).map(|v| format!("{v};{}", fractions(&fo)))
        }
        "nullspace_integer" => {
            let mut out = vec![0; fo.len()];
            nullspace_integer(&a, n, columns, &mut fw, &mut out)
                .map(|v| format!("{v};{}", list(&out)))
        }
        "column_space" => {
            let mut out = vec![0; fo.len()];
            column_space(&a, n, columns, &mut fw, &mut out).map(|v| format!("{v};{}", list(&out)))
        }
        "row_space" => {
            row_space(&a, n, columns, &mut fw, &mut fo).map(|v| format!("{v};{}", fractions(&fo)))
        }
        _ => return Err("unknown spaces function".into()),
    };
    Ok(result.unwrap_or_else(|e| error_name(e).to_owned()))
}

// Remaining spaces rows encode columns;rhs;gram length;particular length;x pairs.
fn spaces_rest(fields: &[&str]) -> Result<String, Box<dyn core::error::Error>> {
    let [name, rows, matrix, descriptor, w, o] = fields else {
        return Err("invalid spaces input".into());
    };
    let n = rows.parse()?;
    let ints = |text: &str| -> Result<Vec<i64>, core::num::ParseIntError> {
        text.split(',')
            .filter(|x| !x.is_empty())
            .map(str::parse)
            .collect()
    };
    let a = ints(matrix)?;
    let args: Vec<_> = descriptor.split(';').collect();
    let [columns, rhs, g, p, entries] = args.as_slice() else {
        return Err("invalid spaces descriptor".into());
    };
    let c = columns.parse()?;
    let b = ints(rhs)?;
    let mut gram = vec![0; g.parse()?];
    let mut particular = vec![Fraction::ZERO; p.parse()?];
    let pairs = ints(entries)?;
    let x = pairs
        .chunks_exact(2)
        .map(|v| {
            let [numerator, denominator] = v else {
                return Err("invalid fraction pair");
            };
            Fraction::new(i128::from(*numerator), i128::from(*denominator))
                .ok_or("invalid fraction input")
        })
        .collect::<Result<Vec<_>, _>>()?;
    let mut work = vec![0; w.parse()?];
    let mut fw = vec![Fraction::ZERO; work.len()];
    let mut out = vec![Fraction::ZERO; o.parse()?];
    let result = match *name {
        "rank_nullity" => rank_nullity(&a, n, c, &mut work).map(|(r, k)| format!("{r},{k}")),
        "solve_general" => {
            solve_general(&a, n, c, &b, &mut fw, &mut particular, &mut out).map(|v| match v {
                GeneralSolution::Inconsistent => "Inconsistent".to_owned(),
                GeneralSolution::Solution { nullity } => {
                    format!("{nullity};{};{}", fractions(&particular), fractions(&out))
                }
            })
        }
        "least_squares_exact" => least_squares_exact(&a, n, c, &b, &mut gram, &mut work, &mut out)
            .map(|()| fractions(&out)),
        "residual_exact" => residual_exact(&a, n, c, &b, &x, &mut out)
            .map(|v| format!("{}/{};{}", v.numer(), v.denom(), fractions(&out))),
        "projection_matrix" => {
            projection_matrix(&a, n, c, &mut gram, &mut fw, &mut out).map(|()| fractions(&out))
        }
        _ => return Err("unknown spaces function".into()),
    };
    Ok(result.unwrap_or_else(|e| error_name(e).to_owned()))
}

fn row(input: &str) -> Result<String, Box<dyn core::error::Error>> {
    let fields: Vec<_> = input.split('\t').collect();
    let [name, dimension, matrix, rhs, work_len, out_len] = fields.as_slice() else {
        return Err("invalid embedded input".into());
    };
    match *name {
        "rank_nullity"
        | "solve_general"
        | "least_squares_exact"
        | "residual_exact"
        | "projection_matrix" => return spaces_rest(&fields),
        "nullspace" | "nullspace_integer" | "column_space" | "row_space" => {
            return spaces_row(&fields);
        }
        _ => {}
    }
    let n = dimension.parse::<usize>()?;
    let parse = |s: &str| -> Result<Vec<i64>, core::num::ParseIntError> {
        if s.is_empty() {
            Ok(Vec::new())
        } else {
            s.split(',').map(str::parse).collect()
        }
    };
    let a = parse(matrix)?;
    let b = if matches!(*name, "rank" | "rref") {
        Vec::new()
    } else {
        parse(rhs)?
    };
    let mut work = vec![0; work_len.parse()?];
    let mut out = vec![0; out_len.parse()?];
    let mut fw = vec![Fraction::ZERO; work.len()];
    let mut fo = vec![Fraction::ZERO; out.len()];
    let result = match *name {
        "inverse" => inverse(&a, n, &mut fw, &mut fo).map(|()| fractions(&fo)),
        "inverse_with_determinant" => {
            let mut dw = vec![0; rhs.parse()?];
            inverse_with_determinant(&a, n, &mut fw, &mut dw, &mut fo)
                .map(|v| format!("{v};{}", fractions(&fo)))
        }
        "matrix_power" => {
            matrix_power(&a, n, rhs.parse()?, &mut fw, &mut fo).map(|()| fractions(&fo))
        }
        "trace" => trace(&a, n).map(|v| v.to_string()),
        "transpose" => {
            let mut values = vec![0; out.len()];
            transpose(&a, n, rhs.parse()?, &mut values).map(|()| list(&values))
        }
        "multiply" => {
            let [k, c, entries @ ..] = b.as_slice() else {
                return Err("invalid embedded multiplication input".into());
            };
            multiply(
                &a,
                entries,
                (n, (*k).try_into()?, (*c).try_into()?),
                &mut out,
            )
            .map(|()| list(&out))
        }
        "identity" => {
            let mut values = vec![0; out.len()];
            identity(n, &mut values).map(|()| list(&values))
        }
        "is_symmetric" => is_symmetric(&a, n).map(|v| v.to_string()),
        "is_positive_definite_exact" => {
            is_positive_definite_exact(&a, n, &mut fw).map(|v| v.to_string())
        }
        "rank" => rank(&a, n, rhs.parse()?, &mut work).map(|v| v.to_string()),
        "rref" => rref(&a, n, rhs.parse()?, &mut fo).map(|v| format!("{v};{}", fractions(&fo))),
        "determinant" => determinant(&a, n, &mut work).map(|v| v.to_string()),
        "characteristic_polynomial" => {
            characteristic_polynomial(&a, n, &mut work, &mut out).map(|()| list(&out))
        }
        "adjugate" => adjugate(&a, n, &mut work, &mut out).map(|()| list(&out)),
        "solve" => solve(&a, n, &b, &mut work, &mut out).map(|v| format!("{v};{}", list(&out))),
        _ => return Err("unknown embedded function".into()),
    };
    Ok(result.unwrap_or_else(|e| error_name(e).to_owned()))
}

fn main() -> Result<(), Box<dyn core::error::Error>> {
    let mut output = io::BufWriter::new(io::stdout().lock());
    for input in blood_table::INPUTS
        .iter()
        .chain(blood_table::INVERSE_INPUTS)
        .chain(blood_table::SPACES_INPUTS)
        .chain(blood_table::SPACES_REST_INPUTS)
    {
        writeln!(output, "{input}\t{}", row(input)?)?;
    }
    for error in [
        Error::InvalidInput {
            name: "a",
            reason: "invalid",
        },
        Error::Length {
            name: "a",
            expected: 4,
            found: 3,
        },
        Error::Overflow {
            function: "determinant",
        },
        Error::Singular,
        Error::RankDeficient,
        Error::Write,
    ] {
        writeln!(output, "error\t{}\t{error}", error_name(error))?;
    }
    output.flush()?;
    Ok(())
}
