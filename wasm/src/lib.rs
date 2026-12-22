//! Named wasm exports for the JavaScript wrapper. No pointers cross this boundary.
use core::cell::RefCell;
use ricemath_linalg_small::{
    Error, Ratio,
    determinant::determinant,
    polynomial::characteristic_polynomial,
    rank, rref,
    solve::{adjugate, solve},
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
        let size = rows.checked_mul(columns).ok_or(SIZE)?;
        if self.a.len() != size {
            return Err(Error::Length {
                name: "a",
                expected: size,
                found: self.a.len(),
            });
        }
        if op == 5 {
            let mut out = buffer(
                size,
                Ratio {
                    numerator: 0,
                    denominator: 1,
                },
            )?;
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
                .zip(out.iter().flat_map(|r| [r.numerator, r.denominator]))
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

/// Run operation 0..5: determinant, solve, adjugate, polynomial, rank and rref.
/// Errors return 1 for input, 2 for length, 3 for overflow, 4 for singularity or 5 for a writer.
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
