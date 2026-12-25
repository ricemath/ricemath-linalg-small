//! Exact rank and reduced row echelon form of integer matrices.

use crate::Error;

const RANK: Error = Error::Overflow { function: "rank" };
const RREF: Error = Error::Overflow { function: "rref" };
pub(crate) const ZERO: Ratio = Ratio {
    numerator: 0,
    denominator: 1,
};

/// A rational entry of a reduced row echelon form.
///
/// Values returned by [`rref`] have a positive denominator and no common factor.
/// Zero is `0/1`. The public fields let the caller supply an output buffer;
/// their initial values are ignored by [`rref`].
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Ratio {
    /// The numerator, with the sign of the value.
    pub numerator: i128,
    /// The positive denominator of a returned value.
    pub denominator: i128,
}

/// The rank over the rationals of the `rows` by `columns` integer matrix `a`: the number of rows
/// that do not depend on the other rows. Use it to see how many equations really add information.
/// Entries are stored row by row. A matrix with either dimension zero has rank zero.
/// Uses integer fraction-free elimination; `work` needs at least `rows * columns`
/// items. Its content after the call has no meaning. Extra buffer items are unchanged.
///
/// # How it fits
/// [`rref`] gives the same number and also the echelon form. For a square matrix, a rank below
/// `n` means that [`determinant`](crate::determinant::determinant) is 0. For the idea see
/// [rank](https://en.wikipedia.org/wiki/Rank_(linear_algebra)).
///
/// # Errors
/// [`Error::Length`] names `a` if its length is not `rows * columns`, or `work`
/// if it is too short. [`Error::Overflow`] means that the shape does not fit in
/// `usize`, or an exact intermediate value does not fit in `i128`.
///
/// # References
///
/// - Method: `docs/methods/echelon.md#rank`.
/// - Work bareiss1968 (algorithm, locator missing, read none).
///
/// # Examples
/// ```
/// use ricemath_linalg_small::echelon::rank;
/// let mut work = [0; 6];
/// assert_eq!(rank(&[0, 2, 4, 0, 3, 6], 2, 3, &mut work), Ok(1));
/// ```
pub fn rank(a: &[i64], rows: usize, columns: usize, work: &mut [i128]) -> Result<usize, Error> {
    let size = rows.checked_mul(columns).ok_or(RANK)?;
    check("a", a.len() == size, size, a.len())?;
    check("work", work.len() >= size, size, work.len())?;
    if size == 0 {
        return Ok(0);
    }
    let mut rest = work.get_mut(..size).ok_or(RANK)?;
    for (to, &from) in rest.iter_mut().zip(a) {
        *to = i128::from(from);
    }
    let mut pivots = 0;
    let mut previous = 1_i128;
    for c in 0..columns {
        let Some(found) = rest
            .chunks_exact(columns)
            .position(|r| r.get(c).is_some_and(|&x| x != 0))
        else {
            continue;
        };
        let (pivot_row, others) = rest.split_at_mut(columns);
        if found > 0 {
            if let Some(other) = others.chunks_exact_mut(columns).nth(found - 1) {
                pivot_row.swap_with_slice(other);
            }
        }
        let pivot = pivot_row.get(c).copied().ok_or(RANK)?;
        for row in others.chunks_exact_mut(columns) {
            let factor = row.get(c).copied().ok_or(RANK)?;
            for (x, &p) in row.iter_mut().zip(pivot_row.iter()).skip(c + 1) {
                let left = x.checked_mul(pivot).ok_or(RANK)?;
                let right = factor.checked_mul(p).ok_or(RANK)?;
                *x = left
                    .checked_sub(right)
                    .and_then(|v| v.checked_div(previous))
                    .ok_or(RANK)?;
            }
            *row.get_mut(c).ok_or(RANK)? = 0;
        }
        previous = pivot;
        pivots += 1;
        rest = others;
        if rest.is_empty() {
            break;
        }
    }
    Ok(pivots)
}

/// The reduced row echelon form over the rationals of the integer matrix `a`: a staircase shape
/// in which each pivot is 1. Use it to see which unknowns of a system are free.
/// The result is its rank. The matrix has `rows` rows and `columns` columns,
/// stored row by row. `out` needs at least `rows * columns` entries.
/// Each returned fraction is reduced and has a positive denominator.
/// A matrix with either dimension zero has rank zero.
///
/// Initial values in `out` are ignored. Extra output items are unchanged.
/// On a length or shape error `out` is unchanged. On arithmetic overflow its
/// matrix entries have no meaning.
///
/// # How it fits
/// [`rank`] gives only the count, and uses plain integers. [`solve`](crate::solve::solve) gives
/// the answer of a square system with one answer. For the method see
/// [Gaussian elimination](https://en.wikipedia.org/wiki/Gaussian_elimination).
///
/// # Errors
/// [`Error::Length`] names `a` if its length is not `rows * columns`, or `out`
/// if it is too short. [`Error::Overflow`] means that the shape does not fit in
/// `usize`, or an exact intermediate value does not fit in `i128`.
///
/// # References
///
/// - Method: `docs/methods/echelon.md#rref`.
///
/// # Examples
/// ```
/// use ricemath_linalg_small::echelon::{Ratio, rref};
/// let mut out = [Ratio { numerator: 0, denominator: 1 }; 6];
/// assert_eq!(rref(&[2, 0, 1, 0, 0, 0], 2, 3, &mut out), Ok(1));
/// assert_eq!(out[2], Ratio { numerator: 1, denominator: 2 });
/// ```
pub fn rref(a: &[i64], rows: usize, columns: usize, out: &mut [Ratio]) -> Result<usize, Error> {
    let size = rows.checked_mul(columns).ok_or(RREF)?;
    check("a", a.len() == size, size, a.len())?;
    check("out", out.len() >= size, size, out.len())?;
    if size == 0 {
        return Ok(0);
    }
    let m = out.get_mut(..size).ok_or(RREF)?;
    for (to, &from) in m.iter_mut().zip(a) {
        *to = Ratio {
            numerator: i128::from(from),
            denominator: 1,
        };
    }
    reduce_in_place(m, rows, columns)
}

/// Reduce a matrix of fractions to reduced row echelon form in place. Gives the rank.
pub(crate) fn reduce_in_place(
    m: &mut [Ratio],
    rows: usize,
    columns: usize,
) -> Result<usize, Error> {
    let mut pivots = 0;
    for c in 0..columns {
        let (head, tail) = m.split_at_mut(pivots * columns);
        let Some(found) = tail
            .chunks_exact(columns)
            .position(|r| r.get(c).is_some_and(|x| x.numerator != 0))
        else {
            continue;
        };
        let (pivot_row, others) = tail.split_at_mut(columns);
        if found > 0 {
            if let Some(other) = others.chunks_exact_mut(columns).nth(found - 1) {
                pivot_row.swap_with_slice(other);
            }
        }
        let pivot = pivot_row.get(c).copied().ok_or(RREF)?;
        for x in pivot_row.iter_mut().skip(c) {
            *x = product(*x, pivot, true)?;
        }
        for row in head
            .chunks_exact_mut(columns)
            .chain(others.chunks_exact_mut(columns))
        {
            reduce_row(row, pivot_row, c)?;
        }
        pivots += 1;
        if pivots == rows {
            break;
        }
    }
    Ok(pivots)
}

/// Eliminate a pivot column from one rational row.
fn reduce_row(row: &mut [Ratio], pivot: &[Ratio], c: usize) -> Result<(), Error> {
    let factor = row.get(c).copied().ok_or(RREF)?;
    if factor.numerator != 0 {
        for (x, &p) in row.iter_mut().zip(pivot).skip(c + 1) {
            *x = difference(*x, product(factor, p, false)?)?;
        }
        *row.get_mut(c).ok_or(RREF)? = ZERO;
    }
    Ok(())
}

/// The greatest common divisor of two magnitudes.
fn gcd(mut a: u128, mut b: u128) -> u128 {
    while b != 0 {
        (a, b) = (b, a % b);
    }
    a
}

/// Convert a magnitude and sign, including the magnitude of `i128::MIN`.
fn signed(magnitude: u128, negative: bool) -> Result<i128, Error> {
    if negative && magnitude == i128::MIN.unsigned_abs() {
        return Ok(i128::MIN);
    }
    let value = i128::try_from(magnitude).map_err(|_| RREF)?;
    if negative {
        value.checked_neg().ok_or(RREF)
    } else {
        Ok(value)
    }
}

/// Divide a signed integer by a positive magnitude known to divide it.
fn divide(value: i128, divisor: u128) -> Result<i128, Error> {
    let magnitude = value.unsigned_abs().checked_div(divisor).ok_or(RREF)?;
    signed(magnitude, value < 0)
}

/// Reduce a fraction and put its sign in the numerator.
pub(crate) fn ratio(n: i128, d: i128) -> Result<Ratio, Error> {
    if d == 0 {
        return Err(RREF);
    }
    if n == 0 {
        return Ok(ZERO);
    }
    let common = gcd(n.unsigned_abs(), d.unsigned_abs());
    Ok(Ratio {
        numerator: signed(n.unsigned_abs() / common, (n < 0) != (d < 0))?,
        denominator: i128::try_from(d.unsigned_abs() / common).map_err(|_| RREF)?,
    })
}

/// Multiply fractions, or divide them, with cross cancellation before products.
pub(crate) fn product(a: Ratio, b: Ratio, invert: bool) -> Result<Ratio, Error> {
    let (n, d) = if invert {
        (b.denominator, b.numerator)
    } else {
        (b.numerator, b.denominator)
    };
    if d == 0 {
        return Err(RREF);
    }
    let left = gcd(a.numerator.unsigned_abs(), d.unsigned_abs());
    let right = gcd(n.unsigned_abs(), a.denominator.unsigned_abs());
    let numerator = divide(a.numerator, left)?
        .checked_mul(divide(n, right)?)
        .ok_or(RREF)?;
    let denominator = divide(a.denominator, right)?
        .checked_mul(divide(d, left)?)
        .ok_or(RREF)?;
    ratio(numerator, denominator)
}

/// Subtract reduced fractions using the least common denominator.
pub(crate) fn difference(a: Ratio, b: Ratio) -> Result<Ratio, Error> {
    let common = i128::try_from(gcd(
        a.denominator.unsigned_abs(),
        b.denominator.unsigned_abs(),
    ))
    .map_err(|_| RREF)?;
    let left = a
        .numerator
        .checked_mul(b.denominator / common)
        .ok_or(RREF)?;
    let right = b
        .numerator
        .checked_mul(a.denominator / common)
        .ok_or(RREF)?;
    let numerator = left.checked_sub(right).ok_or(RREF)?;
    // Cancel any factor shared with the denominator gcd before forming the denominator.
    let cancel = gcd(numerator.unsigned_abs(), common.unsigned_abs());
    let denominator = (a.denominator / common)
        .checked_mul(divide(b.denominator, cancel)?)
        .ok_or(RREF)?;
    ratio(divide(numerator, cancel)?, denominator)
}

/// Add two reduced fractions.
pub(crate) fn sum(a: Ratio, b: Ratio) -> Result<Ratio, Error> {
    let negated = Ratio {
        numerator: b.numerator.checked_neg().ok_or(RREF)?,
        denominator: b.denominator,
    };
    difference(a, negated)
}

/// Check the length of a named argument.
fn check(name: &'static str, good: bool, expected: usize, found: usize) -> Result<(), Error> {
    if good {
        Ok(())
    } else {
        Err(Error::Length {
            name,
            expected,
            found,
        })
    }
}
