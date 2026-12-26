//! C99 boundary for the inverse, space and least-squares functions.
//!
//! The public C header lists these exports (`tools/gen_capi.py` reads this file). The symbol
//! names keep the prefix `rm_python_` for the Python package; other languages use the same names.
//! Every function has the same shape. Results are rationals (an integer has denominator 1) in
//! `out`; `counts[0]` is the primary count and `counts[1]` the number of rationals written.
//! The boundary allocates its own work memory.
use super::{
    Detail, Fault, Input, Integer, Matrix, Rational, Rationals, describe, input, validate,
};
use core::{mem, slice};
use ricemath_linalg_small::{
    Error, Fraction,
    inverse::{
        identity, inverse, inverse_with_determinant, is_positive_definite_exact, is_symmetric,
        matrix_power, multiply, trace, transpose,
    },
    spaces::{
        GeneralSolution, column_space, least_squares_exact, nullspace, nullspace_integer,
        projection_matrix, rank_nullity, residual_exact, row_space, solve_general,
    },
};

#[derive(Clone, Copy)]
enum Op {
    Inverse,
    InverseDet,
    Power,
    Trace,
    Transpose,
    Multiply,
    Identity,
    Symmetric,
    PosDef,
    Null,
    NullInt,
    ColSpace,
    RowSpace,
    RankNullity,
    General,
    LeastSquares,
    Residual,
    Projection,
}
#[derive(Clone, Copy)]
struct Call {
    a: Matrix,
    b: Input,
    x: Rationals,
    param: i64,
    out: Rationals,
    counts: *mut usize,
    op: Op,
}
const ZERO: Fraction = Fraction::ZERO;
fn whole(value: i128) -> Rational {
    Rational {
        numerator: value.into(),
        denominator: 1_i128.into(),
    }
}
fn ratio(value: Fraction) -> Rational {
    Rational {
        numerator: value.numer().into(),
        denominator: value.denom().into(),
    }
}
fn wide(value: Integer) -> i128 {
    (i128::from(value.high) << 64) | i128::from(value.low)
}
fn wholes<T: Into<i128> + Copy>(values: &[T]) -> Vec<Rational> {
    values.iter().map(|&v| whole(v.into())).collect()
}
fn ratios(values: &[Fraction]) -> Vec<Rational> {
    values.iter().copied().map(ratio).collect()
}
fn size(a: usize, b: usize) -> Result<usize, Fault> {
    a.checked_mul(b).ok_or(Fault(3, "a", "size overflow"))
}
fn first<T: Clone>(values: &[T], count: usize) -> Result<Vec<T>, Fault> {
    values
        .get(..count)
        .map(<[T]>::to_vec)
        .ok_or(Fault(5, "", "internal error"))
}
/// Result values and the primary count.
type Done = (Vec<Rational>, usize);
fn square(c: &Call) -> Result<usize, Fault> {
    if c.a.rows == c.a.columns {
        Ok(c.a.rows)
    } else {
        Err(Fault(1, "a", "matrix must be square"))
    }
}
fn limit(c: &Call, count: usize) -> Result<usize, Fault> {
    if count > c.out.len {
        return Err(Fault(2, "out", "wrong length"));
    }
    Ok(count)
}
fn spaces(c: &Call, a: &[i64]) -> Result<Done, Fault> {
    let (r, n) = (c.a.rows, c.a.columns);
    let len = a.len();
    let square_size = size(n, n)?;
    let mut work = vec![ZERO; len];
    Ok(match c.op {
        Op::Null => {
            let mut out = vec![ZERO; square_size];
            let k = nullspace(a, r, n, &mut work, &mut out)?;
            (ratios(&first(&out, size(k, n)?)?), k)
        }
        Op::NullInt => {
            let mut out = vec![0_i128; square_size];
            let k = nullspace_integer(a, r, n, &mut work, &mut out)?;
            (wholes(&first(&out, size(k, n)?)?), k)
        }
        Op::ColSpace => {
            let mut out = vec![0_i64; len];
            let k = column_space(a, r, n, &mut work, &mut out)?;
            (wholes(&first(&out, size(k, r)?)?), k)
        }
        Op::RowSpace => {
            let mut out = vec![ZERO; len];
            let k = row_space(a, r, n, &mut work, &mut out)?;
            (ratios(&first(&out, size(k, n)?)?), k)
        }
        _ => {
            let mut wide_work = vec![0_i128; len];
            let (rank, nullity) = rank_nullity(a, r, n, &mut wide_work)?;
            (
                vec![whole(
                    i128::try_from(nullity).map_err(|_| Fault(3, "a", "size overflow"))?,
                )],
                rank,
            )
        }
    })
}
fn fitting(c: &Call, a: &[i64], b: &[i64]) -> Result<Done, Fault> {
    let (r, n) = (c.a.rows, c.a.columns);
    let len = a.len();
    let square_size = size(n, n)?;
    let mut gram = vec![0_i64; square_size + n];
    Ok(match c.op {
        Op::General => {
            let mut work = vec![ZERO; size(r, n + 1)?];
            let mut particular = vec![ZERO; n];
            let mut basis = vec![ZERO; square_size];
            match solve_general(a, r, n, b, &mut work, &mut particular, &mut basis)? {
                GeneralSolution::Solution { nullity } => {
                    let mut all = ratios(&particular);
                    all.extend(ratios(&first(&basis, size(nullity, n)?)?));
                    (all, nullity + 1)
                }
                GeneralSolution::Inconsistent => (Vec::new(), 0),
            }
        }
        Op::LeastSquares => {
            let mut work = vec![0_i128; size(n, n + 2)?];
            let mut out = vec![ZERO; n];
            least_squares_exact(a, r, n, b, &mut gram, &mut work, &mut out)?;
            (ratios(&out), 0)
        }
        _ => {
            let mut work = vec![ZERO; size(3, square_size)? + len];
            let mut out = vec![ZERO; size(r, r)?];
            projection_matrix(a, r, n, &mut gram, &mut work, &mut out)?;
            (ratios(&out), 0)
        }
    })
}
fn compute(c: &Call) -> Result<Done, Fault> {
    // SAFETY: the entry point validated size and alignment; the caller guarantees readable memory.
    let a = unsafe { input(c.a.data, c.a.len) };
    // SAFETY: as above, for the right side.
    let b = unsafe { input(c.b.data, c.b.len) };
    if size(c.a.rows, c.a.columns)? != c.a.len && !matches!(c.op, Op::Identity) {
        return Err(Fault(2, "a", "wrong length"));
    }
    let (r, n, len) = (c.a.rows, c.a.columns, a.len());
    Ok(match c.op {
        Op::Inverse | Op::InverseDet | Op::Power => {
            let k = square(c)?;
            let mut work = vec![ZERO; size(5, len)?];
            let mut out = vec![ZERO; len];
            let mut all;
            match c.op {
                Op::Inverse => {
                    inverse(a, k, &mut work, &mut out)?;
                    all = ratios(&out);
                }
                Op::InverseDet => {
                    let mut det_work = vec![0_i128; len];
                    let det = inverse_with_determinant(a, k, &mut work, &mut det_work, &mut out)?;
                    all = ratios(&out);
                    all.push(whole(det));
                }
                _ => {
                    matrix_power(a, k, c.param, &mut work, &mut out)?;
                    all = ratios(&out);
                }
            }
            (all, 0)
        }
        Op::Trace => (vec![whole(trace(a, square(c)?)?)], 0),
        Op::Transpose => {
            let mut out = vec![0_i64; len];
            transpose(a, r, n, &mut out)?;
            (wholes(&out), 0)
        }
        Op::Multiply => {
            let cols = usize::try_from(c.param).map_err(|_| Fault(1, "b", "invalid width"))?;
            let total = limit(c, size(r, cols)?)?;
            let mut out = vec![0_i128; total];
            multiply(a, b, (r, n, cols), &mut out)?;
            (wholes(&out), 0)
        }
        Op::Identity => {
            let k = usize::try_from(c.param).map_err(|_| Fault(1, "n", "invalid size"))?;
            let mut out = vec![0_i64; limit(c, size(k, k)?)?];
            identity(k, &mut out)?;
            (wholes(&out), 0)
        }
        Op::Symmetric => (Vec::new(), usize::from(is_symmetric(a, square(c)?)?)),
        Op::PosDef => {
            let mut work = vec![ZERO; len];
            (
                Vec::new(),
                usize::from(is_positive_definite_exact(a, square(c)?, &mut work)?),
            )
        }
        Op::Null | Op::NullInt | Op::ColSpace | Op::RowSpace | Op::RankNullity => spaces(c, a)?,
        Op::Residual => {
            // SAFETY: validated like the other inputs; the caller guarantees readable memory.
            let raw = unsafe { slice::from_raw_parts(c.x.data.cast_const(), c.x.len) };
            // A pair that is not a fraction (zero denominator) fails like an overflow, after the
            // length checks of the function.
            let mut bad = false;
            let x: Vec<Fraction> = raw
                .iter()
                .map(|v| {
                    Fraction::new(wide(v.numerator), wide(v.denominator)).unwrap_or_else(|| {
                        bad = true;
                        ZERO
                    })
                })
                .collect();
            let mut out = vec![ZERO; r];
            let norm = residual_exact(a, r, n, b, &x, &mut out)?;
            if bad && r > 0 {
                return Err(Error::Overflow { function: "rref" }.into());
            }
            let mut all = ratios(&out);
            all.push(ratio(norm));
            (all, 0)
        }
        _ => fitting(c, a, b)?,
    })
}
fn finish(c: &Call, done: Done) -> Result<(), Fault> {
    let (values, count) = done;
    if values.len() > c.out.len {
        return Err(Fault(2, "out", "wrong length"));
    }
    for (i, v) in values.iter().enumerate() {
        // SAFETY: the count is within the validated output capacity; the output is disjoint.
        unsafe { c.out.data.wrapping_add(i).write(*v) };
    }
    // SAFETY: counts was validated for two writable items.
    unsafe { c.counts.write(count) };
    // SAFETY: as above, for the second item.
    unsafe { c.counts.wrapping_add(1).write(values.len()) };
    Ok(())
}
fn run(c: Call) -> Result<(), Fault> {
    validate(c.a.data, c.a.len, "a")?;
    validate(c.b.data, c.b.len, "b")?;
    validate(c.x.data, c.x.len, "x")?;
    validate(c.out.data, c.out.len, "out")?;
    validate(c.counts, 2, "counts")?;
    let done = compute(&c)?;
    finish(&c, done)
}
unsafe fn execute(c: Call, detail: *mut Detail) -> i32 {
    if let Err(fault) = validate(detail, usize::from(!detail.is_null()), "detail") {
        return fault.0;
    }
    let result = std::panic::catch_unwind(|| run(c));
    let fault = match result {
        Ok(Ok(())) => Fault(0, "", ""),
        Ok(Err(fault)) => fault,
        Err(payload) => {
            mem::forget(payload);
            Fault(5, "", "internal panic")
        }
    };
    if !detail.is_null() {
        // SAFETY: detail was validated and the caller provides a writable, disjoint object.
        unsafe { detail.write(describe(fault)) };
    }
    fault.0
}

/// Compute `inverse` with the same rule as the Rust function. Results are rationals in `out`;
/// `counts[0]` is the primary count and `counts[1]` the number of rationals written.
/// Errors return status 1 through 5 and leave the outputs unchanged.
///
/// # Safety
/// Nonempty buffers must be live for their declared extent. `counts` must hold two writable
/// items. All buffers, `counts` and `detail` must be disjoint. Null only for empty buffers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_python_inverse(
    a: Matrix,
    b: Input,
    x: Rationals,
    param: i64,
    out: Rationals,
    counts: *mut usize,
    detail: *mut Detail,
) -> i32 {
    let call = Call {
        a,
        b,
        x,
        param,
        out,
        counts,
        op: Op::Inverse,
    };
    // SAFETY: The caller guarantees the documented buffer contract.
    unsafe { execute(call, detail) }
}

/// Compute `inverse_with_determinant` with the same rule as the Rust function. Results are rationals in `out`;
/// `counts[0]` is the primary count and `counts[1]` the number of rationals written.
/// Errors return status 1 through 5 and leave the outputs unchanged.
///
/// # Safety
/// Nonempty buffers must be live for their declared extent. `counts` must hold two writable
/// items. All buffers, `counts` and `detail` must be disjoint. Null only for empty buffers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_python_inverse_with_determinant(
    a: Matrix,
    b: Input,
    x: Rationals,
    param: i64,
    out: Rationals,
    counts: *mut usize,
    detail: *mut Detail,
) -> i32 {
    let call = Call {
        a,
        b,
        x,
        param,
        out,
        counts,
        op: Op::InverseDet,
    };
    // SAFETY: The caller guarantees the documented buffer contract.
    unsafe { execute(call, detail) }
}

/// Compute `matrix_power` with the same rule as the Rust function. Results are rationals in `out`;
/// `counts[0]` is the primary count and `counts[1]` the number of rationals written.
/// Errors return status 1 through 5 and leave the outputs unchanged.
///
/// # Safety
/// Nonempty buffers must be live for their declared extent. `counts` must hold two writable
/// items. All buffers, `counts` and `detail` must be disjoint. Null only for empty buffers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_python_matrix_power(
    a: Matrix,
    b: Input,
    x: Rationals,
    param: i64,
    out: Rationals,
    counts: *mut usize,
    detail: *mut Detail,
) -> i32 {
    let call = Call {
        a,
        b,
        x,
        param,
        out,
        counts,
        op: Op::Power,
    };
    // SAFETY: The caller guarantees the documented buffer contract.
    unsafe { execute(call, detail) }
}

/// Compute `trace` with the same rule as the Rust function. Results are rationals in `out`;
/// `counts[0]` is the primary count and `counts[1]` the number of rationals written.
/// Errors return status 1 through 5 and leave the outputs unchanged.
///
/// # Safety
/// Nonempty buffers must be live for their declared extent. `counts` must hold two writable
/// items. All buffers, `counts` and `detail` must be disjoint. Null only for empty buffers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_python_trace(
    a: Matrix,
    b: Input,
    x: Rationals,
    param: i64,
    out: Rationals,
    counts: *mut usize,
    detail: *mut Detail,
) -> i32 {
    let call = Call {
        a,
        b,
        x,
        param,
        out,
        counts,
        op: Op::Trace,
    };
    // SAFETY: The caller guarantees the documented buffer contract.
    unsafe { execute(call, detail) }
}

/// Compute `transpose` with the same rule as the Rust function. Results are rationals in `out`;
/// `counts[0]` is the primary count and `counts[1]` the number of rationals written.
/// Errors return status 1 through 5 and leave the outputs unchanged.
///
/// # Safety
/// Nonempty buffers must be live for their declared extent. `counts` must hold two writable
/// items. All buffers, `counts` and `detail` must be disjoint. Null only for empty buffers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_python_transpose(
    a: Matrix,
    b: Input,
    x: Rationals,
    param: i64,
    out: Rationals,
    counts: *mut usize,
    detail: *mut Detail,
) -> i32 {
    let call = Call {
        a,
        b,
        x,
        param,
        out,
        counts,
        op: Op::Transpose,
    };
    // SAFETY: The caller guarantees the documented buffer contract.
    unsafe { execute(call, detail) }
}

/// Compute `multiply` with the same rule as the Rust function. Results are rationals in `out`;
/// `counts[0]` is the primary count and `counts[1]` the number of rationals written.
/// Errors return status 1 through 5 and leave the outputs unchanged.
///
/// # Safety
/// Nonempty buffers must be live for their declared extent. `counts` must hold two writable
/// items. All buffers, `counts` and `detail` must be disjoint. Null only for empty buffers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_python_multiply(
    a: Matrix,
    b: Input,
    x: Rationals,
    param: i64,
    out: Rationals,
    counts: *mut usize,
    detail: *mut Detail,
) -> i32 {
    let call = Call {
        a,
        b,
        x,
        param,
        out,
        counts,
        op: Op::Multiply,
    };
    // SAFETY: The caller guarantees the documented buffer contract.
    unsafe { execute(call, detail) }
}

/// Compute `identity` with the same rule as the Rust function. Results are rationals in `out`;
/// `counts[0]` is the primary count and `counts[1]` the number of rationals written.
/// Errors return status 1 through 5 and leave the outputs unchanged.
///
/// # Safety
/// Nonempty buffers must be live for their declared extent. `counts` must hold two writable
/// items. All buffers, `counts` and `detail` must be disjoint. Null only for empty buffers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_python_identity(
    a: Matrix,
    b: Input,
    x: Rationals,
    param: i64,
    out: Rationals,
    counts: *mut usize,
    detail: *mut Detail,
) -> i32 {
    let call = Call {
        a,
        b,
        x,
        param,
        out,
        counts,
        op: Op::Identity,
    };
    // SAFETY: The caller guarantees the documented buffer contract.
    unsafe { execute(call, detail) }
}

/// Compute `is_symmetric` with the same rule as the Rust function. Results are rationals in `out`;
/// `counts[0]` is the primary count and `counts[1]` the number of rationals written.
/// Errors return status 1 through 5 and leave the outputs unchanged.
///
/// # Safety
/// Nonempty buffers must be live for their declared extent. `counts` must hold two writable
/// items. All buffers, `counts` and `detail` must be disjoint. Null only for empty buffers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_python_is_symmetric(
    a: Matrix,
    b: Input,
    x: Rationals,
    param: i64,
    out: Rationals,
    counts: *mut usize,
    detail: *mut Detail,
) -> i32 {
    let call = Call {
        a,
        b,
        x,
        param,
        out,
        counts,
        op: Op::Symmetric,
    };
    // SAFETY: The caller guarantees the documented buffer contract.
    unsafe { execute(call, detail) }
}

/// Compute `is_positive_definite_exact` with the same rule as the Rust function. Results are rationals in `out`;
/// `counts[0]` is the primary count and `counts[1]` the number of rationals written.
/// Errors return status 1 through 5 and leave the outputs unchanged.
///
/// # Safety
/// Nonempty buffers must be live for their declared extent. `counts` must hold two writable
/// items. All buffers, `counts` and `detail` must be disjoint. Null only for empty buffers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_python_is_positive_definite_exact(
    a: Matrix,
    b: Input,
    x: Rationals,
    param: i64,
    out: Rationals,
    counts: *mut usize,
    detail: *mut Detail,
) -> i32 {
    let call = Call {
        a,
        b,
        x,
        param,
        out,
        counts,
        op: Op::PosDef,
    };
    // SAFETY: The caller guarantees the documented buffer contract.
    unsafe { execute(call, detail) }
}

/// Compute `nullspace` with the same rule as the Rust function. Results are rationals in `out`;
/// `counts[0]` is the primary count and `counts[1]` the number of rationals written.
/// Errors return status 1 through 5 and leave the outputs unchanged.
///
/// # Safety
/// Nonempty buffers must be live for their declared extent. `counts` must hold two writable
/// items. All buffers, `counts` and `detail` must be disjoint. Null only for empty buffers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_python_nullspace(
    a: Matrix,
    b: Input,
    x: Rationals,
    param: i64,
    out: Rationals,
    counts: *mut usize,
    detail: *mut Detail,
) -> i32 {
    let call = Call {
        a,
        b,
        x,
        param,
        out,
        counts,
        op: Op::Null,
    };
    // SAFETY: The caller guarantees the documented buffer contract.
    unsafe { execute(call, detail) }
}

/// Compute `nullspace_integer` with the same rule as the Rust function. Results are rationals in `out`;
/// `counts[0]` is the primary count and `counts[1]` the number of rationals written.
/// Errors return status 1 through 5 and leave the outputs unchanged.
///
/// # Safety
/// Nonempty buffers must be live for their declared extent. `counts` must hold two writable
/// items. All buffers, `counts` and `detail` must be disjoint. Null only for empty buffers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_python_nullspace_integer(
    a: Matrix,
    b: Input,
    x: Rationals,
    param: i64,
    out: Rationals,
    counts: *mut usize,
    detail: *mut Detail,
) -> i32 {
    let call = Call {
        a,
        b,
        x,
        param,
        out,
        counts,
        op: Op::NullInt,
    };
    // SAFETY: The caller guarantees the documented buffer contract.
    unsafe { execute(call, detail) }
}

/// Compute `column_space` with the same rule as the Rust function. Results are rationals in `out`;
/// `counts[0]` is the primary count and `counts[1]` the number of rationals written.
/// Errors return status 1 through 5 and leave the outputs unchanged.
///
/// # Safety
/// Nonempty buffers must be live for their declared extent. `counts` must hold two writable
/// items. All buffers, `counts` and `detail` must be disjoint. Null only for empty buffers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_python_column_space(
    a: Matrix,
    b: Input,
    x: Rationals,
    param: i64,
    out: Rationals,
    counts: *mut usize,
    detail: *mut Detail,
) -> i32 {
    let call = Call {
        a,
        b,
        x,
        param,
        out,
        counts,
        op: Op::ColSpace,
    };
    // SAFETY: The caller guarantees the documented buffer contract.
    unsafe { execute(call, detail) }
}

/// Compute `row_space` with the same rule as the Rust function. Results are rationals in `out`;
/// `counts[0]` is the primary count and `counts[1]` the number of rationals written.
/// Errors return status 1 through 5 and leave the outputs unchanged.
///
/// # Safety
/// Nonempty buffers must be live for their declared extent. `counts` must hold two writable
/// items. All buffers, `counts` and `detail` must be disjoint. Null only for empty buffers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_python_row_space(
    a: Matrix,
    b: Input,
    x: Rationals,
    param: i64,
    out: Rationals,
    counts: *mut usize,
    detail: *mut Detail,
) -> i32 {
    let call = Call {
        a,
        b,
        x,
        param,
        out,
        counts,
        op: Op::RowSpace,
    };
    // SAFETY: The caller guarantees the documented buffer contract.
    unsafe { execute(call, detail) }
}

/// Compute `rank_nullity` with the same rule as the Rust function. Results are rationals in `out`;
/// `counts[0]` is the primary count and `counts[1]` the number of rationals written.
/// Errors return status 1 through 5 and leave the outputs unchanged.
///
/// # Safety
/// Nonempty buffers must be live for their declared extent. `counts` must hold two writable
/// items. All buffers, `counts` and `detail` must be disjoint. Null only for empty buffers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_python_rank_nullity(
    a: Matrix,
    b: Input,
    x: Rationals,
    param: i64,
    out: Rationals,
    counts: *mut usize,
    detail: *mut Detail,
) -> i32 {
    let call = Call {
        a,
        b,
        x,
        param,
        out,
        counts,
        op: Op::RankNullity,
    };
    // SAFETY: The caller guarantees the documented buffer contract.
    unsafe { execute(call, detail) }
}

/// Compute `solve_general` with the same rule as the Rust function. Results are rationals in `out`;
/// `counts[0]` is the primary count and `counts[1]` the number of rationals written.
/// Errors return status 1 through 5 and leave the outputs unchanged.
///
/// # Safety
/// Nonempty buffers must be live for their declared extent. `counts` must hold two writable
/// items. All buffers, `counts` and `detail` must be disjoint. Null only for empty buffers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_python_solve_general(
    a: Matrix,
    b: Input,
    x: Rationals,
    param: i64,
    out: Rationals,
    counts: *mut usize,
    detail: *mut Detail,
) -> i32 {
    let call = Call {
        a,
        b,
        x,
        param,
        out,
        counts,
        op: Op::General,
    };
    // SAFETY: The caller guarantees the documented buffer contract.
    unsafe { execute(call, detail) }
}

/// Compute `least_squares_exact` with the same rule as the Rust function. Results are rationals in `out`;
/// `counts[0]` is the primary count and `counts[1]` the number of rationals written.
/// Errors return status 1 through 5 and leave the outputs unchanged.
///
/// # Safety
/// Nonempty buffers must be live for their declared extent. `counts` must hold two writable
/// items. All buffers, `counts` and `detail` must be disjoint. Null only for empty buffers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_python_least_squares_exact(
    a: Matrix,
    b: Input,
    x: Rationals,
    param: i64,
    out: Rationals,
    counts: *mut usize,
    detail: *mut Detail,
) -> i32 {
    let call = Call {
        a,
        b,
        x,
        param,
        out,
        counts,
        op: Op::LeastSquares,
    };
    // SAFETY: The caller guarantees the documented buffer contract.
    unsafe { execute(call, detail) }
}

/// Compute `residual_exact` with the same rule as the Rust function. Results are rationals in `out`;
/// `counts[0]` is the primary count and `counts[1]` the number of rationals written.
/// Errors return status 1 through 5 and leave the outputs unchanged.
///
/// # Safety
/// Nonempty buffers must be live for their declared extent. `counts` must hold two writable
/// items. All buffers, `counts` and `detail` must be disjoint. Null only for empty buffers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_python_residual_exact(
    a: Matrix,
    b: Input,
    x: Rationals,
    param: i64,
    out: Rationals,
    counts: *mut usize,
    detail: *mut Detail,
) -> i32 {
    let call = Call {
        a,
        b,
        x,
        param,
        out,
        counts,
        op: Op::Residual,
    };
    // SAFETY: The caller guarantees the documented buffer contract.
    unsafe { execute(call, detail) }
}

/// Compute `projection_matrix` with the same rule as the Rust function. Results are rationals in `out`;
/// `counts[0]` is the primary count and `counts[1]` the number of rationals written.
/// Errors return status 1 through 5 and leave the outputs unchanged.
///
/// # Safety
/// Nonempty buffers must be live for their declared extent. `counts` must hold two writable
/// items. All buffers, `counts` and `detail` must be disjoint. Null only for empty buffers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_python_projection_matrix(
    a: Matrix,
    b: Input,
    x: Rationals,
    param: i64,
    out: Rationals,
    counts: *mut usize,
    detail: *mut Detail,
) -> i32 {
    let call = Call {
        a,
        b,
        x,
        param,
        out,
        counts,
        op: Op::Projection,
    };
    // SAFETY: The caller guarantees the documented buffer contract.
    unsafe { execute(call, detail) }
}
