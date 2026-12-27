//! Exact inverse, matrix power, basic matrix helpers and exact definiteness test.
//!
//! Numerical results are exact integers or fractions ([`Fraction`]). There are no floating-point forms and no
//! uncertainty forms: the gain of this crate is the exact result. Each function takes the work
//! memory from the caller. Units: matrices are stored row by row; entries have no unit.
//! Dimensions and buffer lengths count items in `usize`. Input entries span `i64::MIN..=i64::MAX`.
//! Integer outputs and fraction numerators span `i128::MIN..=i128::MAX`; reduced fraction
//! denominators span `1..=i128::MAX`. See each function for shape and buffer limits.

use crate::Error;
use crate::determinant::determinant;
use crate::echelon::{Fraction, difference, product, reduce_in_place, sum};

const INVERSE: Error = Error::Overflow {
    function: "inverse",
};
const ONE: Fraction = Fraction::ONE;

fn length(name: &'static str, expected: usize, found: usize) -> Error {
    Error::Length {
        name,
        expected,
        found,
    }
}

fn empty(name: &'static str) -> Error {
    Error::InvalidInput {
        name,
        reason: "must not be empty",
    }
}

fn int(x: i64) -> Fraction {
    Fraction::from_int(i128::from(x))
}

/// Multiply the `r` by `k` matrix `a` with the `k` by `c` matrix `b` into `out` (`r` by `c`).
pub(crate) fn mul_ratio(
    a: &[Fraction],
    b: &[Fraction],
    (r, k, c): (usize, usize, usize),
    out: &mut [Fraction],
) -> Result<(), Error> {
    for i in 0..r {
        for j in 0..c {
            let mut acc = Fraction::ZERO;
            for t in 0..k {
                let x = a.get(i * k + t).copied().ok_or(INVERSE)?;
                let y = b.get(t * c + j).copied().ok_or(INVERSE)?;
                acc = sum(acc, product(x, y, false)?)?;
            }
            *out.get_mut(i * c + j).ok_or(INVERSE)? = acc;
        }
    }
    Ok(())
}

/// The exact inverse of the `n` by `n` integer matrix `a`, from the reduced row echelon form
/// of `[A | I]`. `work` holds at least `2 * n * n` items and `out` at least `n * n`.
///
/// # Range and units
/// `n` is positive; `n * n` and `2 * n * n` must fit in `usize`.
/// Entries have no unit. Dimensions and buffer lengths count items; see the module limits.
///
/// # Errors
/// [`Error::InvalidInput`] when `n` is 0. [`Error::Length`] for a wrong length of `a`, `work` or
/// `out`. [`Error::Singular`] when a pivot is missing. [`Error::Overflow`] when a value does not
/// fit in `i128` or a shape or buffer size does not fit in `usize`. On error `out` has no meaning.
///
/// # Arithmetic
///
/// Exact integer; no float: the result is exact integer or fraction arithmetic (exact integer; no float).
///
/// # References
///
/// - Method: `docs/methods/inverse.md#inverse`.
///
/// # Examples
/// ```
/// use ricemath_linalg_small::{Fraction, inverse::inverse};
/// let z = Fraction::ZERO;
/// let (mut work, mut out) = ([z; 8], [z; 4]);
/// assert_eq!(inverse(&[2, 1, 5, 3], 2, &mut work, &mut out), Ok(()));
/// assert_eq!(out[0], Fraction::new(3, 1).unwrap());
/// assert_eq!(out[1], Fraction::new(-1, 1).unwrap());
/// ```
pub fn inverse(
    a: &[i64],
    n: usize,
    work: &mut [Fraction],
    out: &mut [Fraction],
) -> Result<(), Error> {
    if n == 0 {
        return Err(empty("n"));
    }
    let size = n.checked_mul(n).ok_or(INVERSE)?;
    let wide = size.checked_mul(2).ok_or(INVERSE)?;
    if a.len() != size {
        return Err(length("a", size, a.len()));
    }
    if work.len() < wide {
        return Err(length("work", wide, work.len()));
    }
    if out.len() < size {
        return Err(length("out", size, out.len()));
    }
    let m = work.get_mut(..wide).ok_or(INVERSE)?;
    let w = 2 * n;
    for (i, row) in m.chunks_exact_mut(w).enumerate() {
        for (j, to) in row.iter_mut().enumerate() {
            *to = match (j < n, a.get(i * n + j)) {
                (true, Some(&x)) => int(x),
                (false, _) if j - n == i => ONE,
                _ => Fraction::ZERO,
            };
        }
    }
    reduce_in_place(m, n, w)?;
    for (i, row) in m.chunks_exact(w).enumerate() {
        if row.get(i).copied() != Some(ONE) {
            return Err(Error::Singular);
        }
    }
    for (to_row, row) in out.chunks_exact_mut(n).zip(m.chunks_exact(w)) {
        to_row.copy_from_slice(row.get(n..).ok_or(INVERSE)?);
    }
    Ok(())
}

/// The inverse and the determinant of `a`. `det_work` holds at least `n * n` items; the rest as
/// in [`inverse`].
///
/// # Range and units
/// The valid range and units are those of [`inverse`] and [`determinant`].
/// Entries have no unit. Dimensions and buffer lengths count items; see the module limits.
///
/// # Errors
/// Errors from [`inverse`] and [`determinant`], in that order. This includes
/// [`Error::Length`] for a short `det_work` and [`Error::Overflow`] in the determinant.
/// The inverse can already be in `out` when the determinant fails.
///
/// # Arithmetic
///
/// Exact integer; no float: the result is exact integer or fraction arithmetic (exact integer; no float).
///
/// # References
///
/// - Method: `docs/methods/inverse.md#inverse_with_determinant`.
///
/// # Examples
/// ```
/// use ricemath_linalg_small::{Fraction, inverse::inverse_with_determinant};
/// let z = Fraction::ZERO;
/// let (mut work, mut out, mut dw) = ([z; 8], [z; 4], [0_i128; 4]);
/// assert_eq!(inverse_with_determinant(&[2, 1, 5, 3], 2, &mut work, &mut dw, &mut out), Ok(1));
/// ```
pub fn inverse_with_determinant(
    a: &[i64],
    n: usize,
    work: &mut [Fraction],
    det_work: &mut [i128],
    out: &mut [Fraction],
) -> Result<i128, Error> {
    inverse(a, n, work, out)?;
    determinant(a, n, det_work)
}

/// The matrix `a` to the integer power `power`, by repeated squaring; a negative power uses the
/// inverse. `work` holds at least `5 * n * n` items, `out` at least `n * n`.
///
/// # Range and units
/// `n` is positive; `5 * n * n` must fit in `usize`. `power` spans `i64::MIN..=i64::MAX`.
/// Entries have no unit. Dimensions and buffer lengths count items; see the module limits.
///
/// # Errors
/// [`Error::InvalidInput`] when `n` is 0. [`Error::Length`] for wrong lengths.
/// [`Error::Singular`] for a negative power of a singular matrix. [`Error::Overflow`] when a
/// value does not fit in `i128` or a shape or buffer size does not fit in `usize`.
///
/// # Arithmetic
///
/// Exact integer; no float: the result is exact integer or fraction arithmetic (exact integer; no float).
///
/// # References
///
/// - Method: `docs/methods/inverse.md#matrix_power`.
///
/// # Examples
/// ```
/// use ricemath_linalg_small::{Fraction, inverse::matrix_power};
/// let z = Fraction::ZERO;
/// let (mut work, mut out) = ([z; 20], [z; 4]);
/// assert_eq!(matrix_power(&[1, 1, 1, 0], 2, 10, &mut work, &mut out), Ok(()));
/// assert_eq!(out[0].numer(), 89);
/// ```
pub fn matrix_power(
    a: &[i64],
    n: usize,
    power: i64,
    work: &mut [Fraction],
    out: &mut [Fraction],
) -> Result<(), Error> {
    if n == 0 {
        return Err(empty("n"));
    }
    let size = n.checked_mul(n).ok_or(INVERSE)?;
    let total = size.checked_mul(5).ok_or(INVERSE)?;
    if a.len() != size {
        return Err(length("a", size, a.len()));
    }
    if work.len() < total {
        return Err(length("work", total, work.len()));
    }
    if out.len() < size {
        return Err(length("out", size, out.len()));
    }
    let (base, rest) = work.split_at_mut(size);
    let (result, rest) = rest.split_at_mut(size);
    let (tmp, spare) = rest.split_at_mut(size);
    if power < 0 {
        inverse(a, n, spare, base)?;
    } else {
        for (to, &x) in base.iter_mut().zip(a) {
            *to = int(x);
        }
    }
    for (i, to) in result.iter_mut().enumerate() {
        *to = if i / n == i % n { ONE } else { Fraction::ZERO };
    }
    let mut e = power.unsigned_abs();
    while e > 0 {
        if e & 1 == 1 {
            mul_ratio(result, base, (n, n, n), tmp)?;
            result.copy_from_slice(tmp);
        }
        e >>= 1;
        if e > 0 {
            mul_ratio(base, base, (n, n, n), tmp)?;
            base.copy_from_slice(tmp);
        }
    }
    out.get_mut(..size).ok_or(INVERSE)?.copy_from_slice(result);
    Ok(())
}

/// The trace of the `n` by `n` matrix `a`.
///
/// # Range and units
/// `n` can be zero; `n * n` must fit in `usize`. The empty trace is 0.
/// Entries have no unit. Dimensions and buffer lengths count items; see the module limits.
///
/// # Errors
/// [`Error::Length`] when `a` has not `n * n` items.
/// [`Error::Overflow`] when `n * n` does not fit in `usize`.
///
/// # Arithmetic
///
/// Exact integer; no float: the result is exact integer or fraction arithmetic (exact integer; no float).
///
/// # References
///
/// - Method: `docs/methods/inverse.md#trace`.
///
/// # Examples
/// ```
/// assert_eq!(ricemath_linalg_small::inverse::trace(&[1, 2, 3, 4], 2), Ok(5));
/// ```
pub fn trace(a: &[i64], n: usize) -> Result<i128, Error> {
    let size = n.checked_mul(n).ok_or(INVERSE)?;
    if a.len() != size {
        return Err(length("a", size, a.len()));
    }
    let mut t = 0_i128;
    for i in 0..n {
        let x = a.get(i * n + i).copied().ok_or(INVERSE)?;
        t = t.checked_add(i128::from(x)).ok_or(INVERSE)?;
    }
    Ok(t)
}

/// The transpose of the `rows` by `columns` matrix `a` into `out` (`columns` by `rows`).
///
/// # Range and units
/// Dimensions can be zero; `rows * columns` must fit in `usize`. Entries remain `i64`.
/// Entries have no unit. Dimensions and buffer lengths count items; see the module limits.
///
/// # Errors
/// [`Error::Length`] for wrong lengths.
/// [`Error::Overflow`] when `rows * columns` does not fit in `usize`.
///
/// # Arithmetic
///
/// Exact integer; no float: the result is exact integer or fraction arithmetic (exact integer; no float).
///
/// # References
///
/// - Method: `docs/methods/inverse.md#transpose`.
///
/// # Examples
/// ```
/// let mut out = [0; 6];
/// assert_eq!(ricemath_linalg_small::inverse::transpose(&[1, 2, 3, 4, 5, 6], 2, 3, &mut out), Ok(()));
/// assert_eq!(out, [1, 4, 2, 5, 3, 6]);
/// ```
pub fn transpose(a: &[i64], rows: usize, columns: usize, out: &mut [i64]) -> Result<(), Error> {
    let size = rows.checked_mul(columns).ok_or(INVERSE)?;
    if a.len() != size {
        return Err(length("a", size, a.len()));
    }
    if out.len() < size {
        return Err(length("out", size, out.len()));
    }
    for (i, &x) in a.iter().enumerate() {
        let (r, c) = (i / columns, i % columns);
        *out.get_mut(c * rows + r).ok_or(INVERSE)? = x;
    }
    Ok(())
}

/// The product of the `r` by `k` matrix `a` and the `k` by `c` matrix `b` into `out`.
///
/// # Range and units
/// Dimensions can be zero; `r * k`, `k * c` and `r * c` must fit in `usize`.
/// Entries have no unit. Dimensions and buffer lengths count items; see the module limits.
///
/// # Errors
/// [`Error::Length`] for wrong lengths. [`Error::Overflow`] when a shape product does not
/// fit in `usize` or an accumulated sum does not fit in `i128`.
///
/// # Arithmetic
///
/// Exact integer; no float: the result is exact integer or fraction arithmetic (exact integer; no float).
///
/// # References
///
/// - Method: `docs/methods/inverse.md#multiply`.
///
/// # Examples
/// ```
/// let mut out = [0_i128; 4];
/// assert_eq!(ricemath_linalg_small::inverse::multiply(&[1, 2, 3, 4], &[5, 6, 7, 8], (2, 2, 2), &mut out), Ok(()));
/// assert_eq!(out, [19, 22, 43, 50]);
/// ```
pub fn multiply(
    a: &[i64],
    b: &[i64],
    (r, k, c): (usize, usize, usize),
    out: &mut [i128],
) -> Result<(), Error> {
    let (sa, sb, so) = (
        r.checked_mul(k).ok_or(INVERSE)?,
        k.checked_mul(c).ok_or(INVERSE)?,
        r.checked_mul(c).ok_or(INVERSE)?,
    );
    if a.len() != sa {
        return Err(length("a", sa, a.len()));
    }
    if b.len() != sb {
        return Err(length("b", sb, b.len()));
    }
    if out.len() < so {
        return Err(length("out", so, out.len()));
    }
    for i in 0..r {
        for j in 0..c {
            let mut acc = 0_i128;
            for t in 0..k {
                let x = i128::from(a.get(i * k + t).copied().ok_or(INVERSE)?);
                let y = i128::from(b.get(t * c + j).copied().ok_or(INVERSE)?);
                acc = acc.checked_add(x * y).ok_or(INVERSE)?;
            }
            *out.get_mut(i * c + j).ok_or(INVERSE)? = acc;
        }
    }
    Ok(())
}

/// The `n` by `n` identity matrix into `out`.
///
/// # Range and units
/// `n` can be zero; `n * n` must fit in `usize`. Output entries are 0 or 1.
/// Entries have no unit. Dimensions and buffer lengths count items; see the module limits.
///
/// # Errors
/// [`Error::Length`] when `out` has fewer than `n * n` items.
/// [`Error::Overflow`] when `n * n` does not fit in `usize`.
///
/// # Arithmetic
///
/// Exact integer; no float: the result is exact integer or fraction arithmetic (exact integer; no float).
///
/// # References
///
/// - Method: `docs/methods/inverse.md#identity`.
///
/// # Examples
/// ```
/// let mut out = [9; 4];
/// assert_eq!(ricemath_linalg_small::inverse::identity(2, &mut out), Ok(()));
/// assert_eq!(out, [1, 0, 0, 1]);
/// ```
pub fn identity(n: usize, out: &mut [i64]) -> Result<(), Error> {
    let size = n.checked_mul(n).ok_or(INVERSE)?;
    if out.len() < size {
        return Err(length("out", size, out.len()));
    }
    for (i, to) in out.iter_mut().take(size).enumerate() {
        *to = i64::from(i / n == i % n);
    }
    Ok(())
}

/// Whether the `n` by `n` matrix `a` equals its transpose.
///
/// # Range and units
/// `n` can be zero; `n * n` must fit in `usize`. The empty matrix is symmetric.
/// Entries have no unit. Dimensions and buffer lengths count items; see the module limits.
///
/// # Errors
/// [`Error::Length`] when `a` has not `n * n` items.
/// [`Error::Overflow`] when `n * n` does not fit in `usize`.
///
/// # Arithmetic
///
/// Exact integer; no float: the result is exact integer or fraction arithmetic (exact integer; no float).
///
/// # References
///
/// - Method: `docs/methods/inverse.md#is_symmetric`.
///
/// # Examples
/// ```
/// assert_eq!(ricemath_linalg_small::inverse::is_symmetric(&[1, 2, 2, 1], 2), Ok(true));
/// ```
pub fn is_symmetric(a: &[i64], n: usize) -> Result<bool, Error> {
    let size = n.checked_mul(n).ok_or(INVERSE)?;
    if a.len() != size {
        return Err(length("a", size, a.len()));
    }
    Ok((0..n).all(|i| (0..i).all(|j| a.get(i * n + j) == a.get(j * n + i))))
}

/// Whether `a` is symmetric positive definite, exactly: elimination without row exchange, with
/// all pivots above 0 (equal to Sylvester's criterion). `work` holds at least `n * n` items.
///
/// # Range and units
/// `n` is positive; `n * n` must fit in `usize`. The output is a Boolean.
/// Entries have no unit. Dimensions and buffer lengths count items; see the module limits.
///
/// # Errors
/// [`Error::InvalidInput`] when `n` is 0. [`Error::Length`] for wrong lengths.
/// [`Error::Overflow`] when `n * n` does not fit in `usize` or an exact fraction operation
/// does not fit in `i128`.
///
/// # Arithmetic
///
/// Exact integer; no float: the result is exact integer or fraction arithmetic (exact integer; no float).
///
/// # References
///
/// - Method: `docs/methods/inverse.md#is_positive_definite_exact`.
///
/// # Examples
/// ```
/// use ricemath_linalg_small::{Fraction, inverse::is_positive_definite_exact};
/// let mut work = [Fraction::ZERO; 4];
/// assert_eq!(is_positive_definite_exact(&[2, -1, -1, 2], 2, &mut work), Ok(true));
/// assert_eq!(is_positive_definite_exact(&[1, 2, 2, 1], 2, &mut work), Ok(false));
/// ```
pub fn is_positive_definite_exact(
    a: &[i64],
    n: usize,
    work: &mut [Fraction],
) -> Result<bool, Error> {
    if n == 0 {
        return Err(empty("n"));
    }
    if !is_symmetric(a, n)? {
        return Ok(false);
    }
    let size = n * n;
    if work.len() < size {
        return Err(length("work", size, work.len()));
    }
    let m = work.get_mut(..size).ok_or(INVERSE)?;
    for (to, &x) in m.iter_mut().zip(a) {
        *to = int(x);
    }
    for k in 0..n {
        let (head, tail) = m.split_at_mut((k + 1) * n);
        let pivot_row = head.get(k * n..).ok_or(INVERSE)?;
        let pivot = pivot_row.get(k).copied().ok_or(INVERSE)?;
        if pivot.numer() <= 0 {
            return Ok(false);
        }
        for row in tail.chunks_exact_mut(n) {
            let factor = product(row.get(k).copied().ok_or(INVERSE)?, pivot, true)?;
            for j in k..n {
                let p = pivot_row.get(j).copied().ok_or(INVERSE)?;
                let x = row.get_mut(j).ok_or(INVERSE)?;
                *x = difference(*x, product(factor, p, false)?)?;
            }
        }
    }
    Ok(true)
}
