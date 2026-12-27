//! Named wasm exports for the JavaScript wrapper. No pointers cross this boundary.
use core::cell::RefCell;
use ricemath_linalg_small::{
    Error, Fraction,
    determinant::determinant,
    inverse as inv,
    polynomial::characteristic_polynomial,
    rank, rref,
    solve::{adjugate, solve},
    spaces::{self, GeneralSolution},
};

#[derive(Default)]
struct State {
    a: Vec<i64>,
    b: Vec<i64>,
    out: Vec<i128>,
    message: String,
}
thread_local! {
    static STATE: RefCell<State> = RefCell::new(State::default());
}
const SIZE: Error = Error::InvalidInput {
    name: "a",
    reason: "size exceeds wasm memory",
};

/// Allocate a zeroed buffer, or report a size error.
fn buffer<T: Clone>(len: usize, value: T) -> Result<Vec<T>, Error> {
    let mut out = Vec::new();
    out.try_reserve_exact(len).map_err(|_| SIZE)?;
    out.resize(len, value);
    Ok(out)
}

impl State {
    /// Call the Rust function and retain the exact result until reset.
    fn run(&mut self, op: u32, rows: usize, columns: usize) -> Result<(), Error> {
        if op >= 6 {
            return self.run_more(op, rows, columns);
        }
        let size = rows.checked_mul(columns).ok_or(SIZE)?;
        if self.a.len() != size {
            return Err(Error::Length {
                name: "a",
                expected: size,
                found: self.a.len(),
            });
        }
        if op == 5 {
            let mut out = buffer(size, Fraction::ZERO)?;
            let pivots = rref(&self.a, rows, columns, &mut out)?;
            self.out = buffer(
                size.checked_mul(2)
                    .and_then(|n| n.checked_add(1))
                    .ok_or(SIZE)?,
                0,
            )?;
            if let Some(first) = self.out.first_mut() {
                *first = i128::try_from(pivots).map_err(|_| SIZE)?;
            }
            for (to, ratio) in self
                .out
                .iter_mut()
                .skip(1)
                .zip(out.iter().flat_map(|r| [r.numer(), r.denom()]))
            {
                *to = ratio;
            }
            return Ok(());
        }
        let work_len = match op {
            1 => rows.checked_add(1).and_then(|n| rows.checked_mul(n)),
            3 => size.checked_mul(2),
            _ => Some(size),
        }
        .ok_or(SIZE)?;
        let mut work = buffer(work_len, 0_i128)?;
        match op {
            0 => self.out = vec![determinant(&self.a, rows, &mut work)?],
            1 => {
                let mut out = buffer(rows, 0_i128)?;
                let denominator = solve(&self.a, rows, &self.b, &mut work, &mut out)?;
                self.out = buffer(rows.checked_add(1).ok_or(SIZE)?, denominator)?;
                for (to, from) in self.out.iter_mut().skip(1).zip(out) {
                    *to = from;
                }
            }
            2 => {
                self.out = buffer(size, 0_i128)?;
                adjugate(&self.a, rows, &mut work, &mut self.out)?;
            }
            3 => {
                self.out = buffer(rows.checked_add(1).ok_or(SIZE)?, 0_i128)?;
                characteristic_polynomial(&self.a, rows, &mut work, &mut self.out)?;
            }
            4 => {
                self.out = vec![
                    i128::try_from(rank(&self.a, rows, columns, &mut work)?).map_err(|_| SIZE)?,
                ];
            }
            _ => {
                return Err(Error::InvalidInput {
                    name: "operation",
                    reason: "unknown operation",
                });
            }
        }
        Ok(())
    }
}

/// The zero fraction, for work buffers.
const ZERO: Fraction = Fraction::ZERO;

/// Flatten fractions to numerator and denominator pairs.
fn pairs(values: &[Fraction]) -> Vec<i128> {
    values.iter().flat_map(|r| [r.numer(), r.denom()]).collect()
}

/// Multiply sizes, or report a size error.
fn mul(a: usize, b: usize) -> Result<usize, Error> {
    a.checked_mul(b).ok_or(SIZE)
}

/// A wrong-length error for an argument.
const fn length(name: &'static str, expected: usize, found: usize) -> Error {
    Error::Length {
        name,
        expected,
        found,
    }
}

/// The count of vectors, as the first item of a list.
fn count_item(count: usize) -> Result<i128, Error> {
    i128::try_from(count).map_err(|_| SIZE)
}

/// Reject a matrix that is not square.
const fn square(rows: usize, columns: usize, name: &'static str) -> Result<(), Error> {
    if rows == columns {
        Ok(())
    } else {
        Err(Error::InvalidInput {
            name,
            reason: "the matrix must be square",
        })
    }
}

/// The unknown operation error.
const UNKNOWN: Error = Error::InvalidInput {
    name: "operation",
    reason: "unknown operation",
};

/// The inputs of an operation: the matrix, the second list and the shape.
struct Args<'a> {
    a: &'a [i64],
    b: &'a [i64],
    rows: usize,
    columns: usize,
    size: usize,
}

/// Operations 6 to 9: inverse, inverse with determinant, power and trace.
fn inverse_op(op: u32, args: &Args<'_>) -> Result<Vec<i128>, Error> {
    let Args {
        a,
        b,
        rows,
        columns,
        size,
    } = *args;
    Ok(match op {
        6 | 7 => {
            square(rows, columns, "a")?;
            let mut work = buffer(mul(size, 2)?, ZERO)?;
            let mut out = buffer(size, ZERO)?;
            let mut list = Vec::new();
            if op == 7 {
                let mut dw = buffer(size, 0_i128)?;
                list.push(inv::inverse_with_determinant(
                    a, rows, &mut work, &mut dw, &mut out,
                )?);
            } else {
                inv::inverse(a, rows, &mut work, &mut out)?;
            }
            list.extend(pairs(&out));
            list
        }
        8 => {
            square(rows, columns, "a")?;
            let [power] = b[..] else {
                return Err(length("b", 1, b.len()));
            };
            let mut work = buffer(mul(size, 5)?, ZERO)?;
            let mut out = buffer(size, ZERO)?;
            inv::matrix_power(a, rows, power, &mut work, &mut out)?;
            pairs(&out)
        }
        9 => {
            square(rows, columns, "a")?;
            vec![inv::trace(a, rows)?]
        }
        _ => return Err(UNKNOWN),
    })
}

/// Operations 10 to 14: transpose, product, identity, symmetry and definiteness.
fn basic_op(op: u32, args: &Args<'_>) -> Result<Vec<i128>, Error> {
    let Args {
        a,
        b,
        rows,
        columns,
        size,
    } = *args;
    Ok(match op {
        10 => {
            let mut out = buffer(size, 0_i64)?;
            inv::transpose(a, rows, columns, &mut out)?;
            out.into_iter().map(i128::from).collect()
        }
        11 => {
            // `a` is rows by columns; `b` is columns by c, and c comes from the length of `b`.
            let c = b.len().checked_div(columns).unwrap_or(0);
            if mul(columns, c)? != b.len() {
                return Err(length("b", mul(columns, c.saturating_add(1))?, b.len()));
            }
            let mut out = buffer(mul(rows, c)?, 0_i128)?;
            inv::multiply(a, b, (rows, columns, c), &mut out)?;
            out
        }
        12 => {
            square(rows, columns, "n")?;
            let mut out = buffer(mul(rows, rows)?, 0_i64)?;
            inv::identity(rows, &mut out)?;
            out.into_iter().map(i128::from).collect()
        }
        13 => {
            square(rows, columns, "a")?;
            vec![i128::from(inv::is_symmetric(a, rows)?)]
        }
        14 => {
            square(rows, columns, "a")?;
            let mut work = buffer(size, ZERO)?;
            vec![i128::from(inv::is_positive_definite_exact(
                a, rows, &mut work,
            )?)]
        }
        _ => return Err(UNKNOWN),
    })
}

/// Operations 15 to 19: null, column and row space, and rank with nullity.
fn spaces_op(op: u32, args: &Args<'_>) -> Result<Vec<i128>, Error> {
    let Args {
        a,
        b: _,
        rows,
        columns,
        size,
    } = *args;
    Ok(match op {
        15 | 18 => {
            let mut work = buffer(size, ZERO)?;
            let mut out = buffer(
                if op == 15 {
                    mul(columns, columns)?
                } else {
                    size
                },
                ZERO,
            )?;
            let count = if op == 15 {
                spaces::nullspace(a, rows, columns, &mut work, &mut out)?
            } else {
                spaces::row_space(a, rows, columns, &mut work, &mut out)?
            };
            let mut list = vec![count_item(count)?];
            list.extend(pairs(out.get(..mul(count, columns)?).unwrap_or(&[])));
            list
        }
        16 => {
            let mut work = buffer(size, ZERO)?;
            let mut out = buffer(mul(columns, columns)?, 0_i128)?;
            let count = spaces::nullspace_integer(a, rows, columns, &mut work, &mut out)?;
            let mut list = vec![count_item(count)?];
            list.extend_from_slice(out.get(..mul(count, columns)?).unwrap_or(&[]));
            list
        }
        17 => {
            let mut work = buffer(size, ZERO)?;
            let mut out = buffer(size, 0_i64)?;
            let count = spaces::column_space(a, rows, columns, &mut work, &mut out)?;
            let mut list = vec![count_item(count)?];
            list.extend(out.iter().take(mul(count, rows)?).map(|v| i128::from(*v)));
            list
        }
        19 => {
            let mut work = buffer(size, 0_i128)?;
            let (r, n) = spaces::rank_nullity(a, rows, columns, &mut work)?;
            vec![count_item(r)?, count_item(n)?]
        }
        _ => return Err(UNKNOWN),
    })
}

/// Operations 20 to 23: general solution, least squares, residual and projection.
fn least_op(op: u32, args: &Args<'_>) -> Result<Vec<i128>, Error> {
    let Args {
        a,
        b,
        rows,
        columns,
        size,
    } = *args;
    Ok(match op {
        20 => {
            let mut work = buffer(mul(rows, columns.saturating_add(1))?, ZERO)?;
            let mut particular = buffer(columns, ZERO)?;
            let mut basis = buffer(mul(columns, columns)?, ZERO)?;
            match spaces::solve_general(
                a,
                rows,
                columns,
                b,
                &mut work,
                &mut particular,
                &mut basis,
            )? {
                GeneralSolution::Inconsistent => vec![0],
                GeneralSolution::Solution { nullity } => {
                    let mut list = vec![1, count_item(nullity)?];
                    list.extend(pairs(&particular));
                    list.extend(pairs(basis.get(..mul(nullity, columns)?).unwrap_or(&[])));
                    list
                }
            }
        }
        21 => {
            let c2 = mul(columns, columns)?;
            let mut gram = buffer(c2.checked_add(columns).ok_or(SIZE)?, 0_i64)?;
            let mut work = buffer(mul(columns, columns.saturating_add(2))?, 0_i128)?;
            let mut out = buffer(columns, ZERO)?;
            spaces::least_squares_exact(a, rows, columns, b, &mut gram, &mut work, &mut out)?;
            pairs(&out)
        }
        22 => {
            // `b` holds the right side (rows items), then x as numerator, denominator pairs.
            let need = rows.checked_add(mul(columns, 2)?).ok_or(SIZE)?;
            if b.len() != need {
                return Err(length("b", need, b.len()));
            }
            let (rhs, xs) = b.split_at(rows);
            // A pair that is not a fraction (zero denominator) fails like an overflow, after the
            // length checks of the function.
            let mut bad = false;
            let x: Vec<Fraction> = xs
                .chunks_exact(2)
                .map(|p| {
                    match p {
                        [numerator, denominator] => {
                            Fraction::new(i128::from(*numerator), i128::from(*denominator))
                                .unwrap_or_else(|| {
                                    bad = true;
                                    ZERO
                                })
                        }
                        _ => {
                            bad = true;
                            ZERO
                        }
                    }
                })
                .collect();
            let mut out = buffer(rows, ZERO)?;
            let norm = spaces::residual_exact(a, rows, columns, rhs, &x, &mut out)?;
            if bad && rows > 0 {
                return Err(Error::Overflow { function: "rref" });
            }
            let mut list = vec![norm.numer(), norm.denom()];
            list.extend(pairs(&out));
            list
        }
        23 => {
            let mut gram = buffer(mul(columns, columns)?, 0_i64)?;
            let work_len = mul(mul(columns, columns)?, 3)?
                .checked_add(size)
                .ok_or(SIZE)?;
            let mut work = buffer(work_len, ZERO)?;
            let mut out = buffer(mul(rows, rows)?, ZERO)?;
            spaces::projection_matrix(a, rows, columns, &mut gram, &mut work, &mut out)?;
            pairs(&out)
        }
        _ => return Err(UNKNOWN),
    })
}

impl State {
    /// Operations 6 to 23: inverse, spaces and least squares. Each result is a flat list.
    fn run_more(&mut self, op: u32, rows: usize, columns: usize) -> Result<(), Error> {
        let size = mul(rows, columns)?;
        let wanted = if op == 12 { 0 } else { size };
        if self.a.len() != wanted {
            return Err(length("a", wanted, self.a.len()));
        }
        let a = core::mem::take(&mut self.a);
        let b = core::mem::take(&mut self.b);
        let args = Args {
            a: &a,
            b: &b,
            rows,
            columns,
            size,
        };
        self.out = match op {
            6..=9 => inverse_op(op, &args)?,
            10..=14 => basic_op(op, &args)?,
            15..=19 => spaces_op(op, &args)?,
            20..=23 => least_op(op, &args)?,
            _ => return Err(UNKNOWN),
        };
        Ok(())
    }
}

/// Release all retained buffers. The wrapper calls this in `finally`.
///
/// ```
/// use ricemath_linalg_small_wasm::{raw_reset, raw_len};
/// raw_reset();
/// assert_eq!(raw_len(false), 0);
/// ```
#[unsafe(no_mangle)]
pub extern "C" fn raw_reset() {
    STATE.with(|cell| *cell.borrow_mut() = State::default());
}

/// Append one exact signed 64-bit input. Return zero, or 1 on capacity failure.
///
/// ```
/// use ricemath_linalg_small_wasm::{raw_reset, raw_push};
/// raw_reset();
/// assert_eq!(raw_push(7, false), 0);
/// raw_reset();
/// ```
#[unsafe(no_mangle)]
pub extern "C" fn raw_push(value: i64, right: bool) -> u32 {
    STATE.with(|cell| {
        let mut state = cell.borrow_mut();
        let target = if right { &mut state.b } else { &mut state.a };
        if target.try_reserve(1).is_err() {
            return 1;
        }
        target.push(value);
        0
    })
}

/// Run operation 0..23: determinant, solve, adjugate, polynomial, rank, rref, then the inverse and
/// spaces functions (6 to 23, see `linalg.js`).
/// Errors return 1 for input, 2 for length, 3 for overflow, 4 for singularity, 5 for a writer or 6
/// for a rank deficiency.
/// The message can be read with `raw_message`. Call `raw_reset` after reading the result or error.
///
/// ```
/// use ricemath_linalg_small_wasm::{raw_reset, raw_run};
/// raw_reset();
/// assert_eq!(raw_run(0, 0, 0), 0);
/// raw_reset();
/// ```
#[unsafe(no_mangle)]
pub extern "C" fn raw_run(op: u32, rows: usize, columns: usize) -> u32 {
    STATE.with(|cell| {
        let mut state = cell.borrow_mut();
        match state.run(op, rows, columns) {
            Ok(()) => 0,
            Err(error) => {
                state.message = error.to_string();
                match error {
                    Error::InvalidInput { .. } => 1,
                    Error::Length { .. } => 2,
                    Error::Overflow { .. } => 3,
                    Error::Singular => 4,
                    Error::RankDeficient => 6,
                    _ => 5,
                }
            }
        }
    })
}

/// Read the output length, or the error message byte length.
///
/// ```
/// use ricemath_linalg_small_wasm::{raw_reset, raw_run, raw_len};
/// raw_reset();
/// assert_eq!(raw_run(0, 1, 1), 2);
/// assert!(raw_len(true) > 0);
/// raw_reset();
/// ```
#[unsafe(no_mangle)]
pub extern "C" fn raw_len(message: bool) -> usize {
    STATE.with(|cell| {
        let state = cell.borrow();
        if message {
            state.message.len()
        } else {
            state.out.len()
        }
    })
}

/// Read a signed 64-bit half of a result. An out-of-range index returns zero.
///
/// ```
/// use ricemath_linalg_small_wasm::{raw_reset, raw_run, raw_word};
/// raw_reset();
/// assert_eq!(raw_run(0, 0, 0), 0);
/// assert_eq!(raw_word(0, false), 1);
/// assert_eq!(raw_word(0, true), 0);
/// raw_reset();
/// ```
#[unsafe(no_mangle)]
pub extern "C" fn raw_word(index: usize, high: bool) -> i64 {
    STATE.with(|cell| {
        let state = cell.borrow();
        let bytes = state.out.get(index).copied().unwrap_or(0).to_le_bytes();
        let mut word = [0; 8];
        for (to, from) in word
            .iter_mut()
            .zip(bytes.iter().skip(if high { 8 } else { 0 }))
        {
            *to = *from;
        }
        i64::from_le_bytes(word)
    })
}

/// Read one error message byte. An out-of-range index returns zero.
///
/// ```
/// use ricemath_linalg_small_wasm::{raw_reset, raw_run, raw_message};
/// raw_reset();
/// assert_eq!(raw_run(0, 1, 1), 2);
/// assert_eq!(raw_message(0), u32::from(b'a'));
/// raw_reset();
/// ```
#[unsafe(no_mangle)]
pub extern "C" fn raw_message(index: usize) -> u32 {
    STATE.with(|cell| {
        u32::from(
            cell.borrow()
                .message
                .as_bytes()
                .get(index)
                .copied()
                .unwrap_or(0),
        )
    })
}

/// Count retained buffer capacity. Zero after reset, including after an error.
///
/// ```
/// use ricemath_linalg_small_wasm::{raw_push, raw_reset, raw_retained};
/// raw_reset();
/// assert_eq!(raw_push(1, false), 0);
/// assert!(raw_retained() > 0);
/// raw_reset();
/// assert_eq!(raw_retained(), 0);
/// ```
#[unsafe(no_mangle)]
pub extern "C" fn raw_retained() -> usize {
    STATE.with(|cell| {
        let state = cell.borrow();
        state
            .a
            .capacity()
            .saturating_add(state.b.capacity())
            .saturating_add(state.out.capacity())
            .saturating_add(state.message.capacity())
    })
}
