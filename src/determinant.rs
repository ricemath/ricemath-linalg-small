//! The exact determinant of an integer matrix.

use crate::Error;

const OVERFLOW: Error = Error::Overflow {
    function: "determinant",
};

/// The exact determinant of the `n` by `n` matrix `a` (row by row): one number that tells if the
/// matrix has an inverse (it does when the number is not 0). Use it to test a square system.
/// The method is the fraction-free elimination of Bareiss: every division is exact and every step
/// is a minor of `a`.
///
/// `work` holds at least `n * n` items; its content after the call has no meaning. The
/// determinant of the 0 by 0 matrix is 1.
///
/// # How it fits
/// [`solve`](crate::solve::solve) uses the same kind of elimination and gives
/// [`Error::Singular`] when this determinant is 0. [`adjugate`](crate::solve::adjugate) is built
/// from determinants of smaller matrices. The last coefficient of
/// [`characteristic_polynomial`](crate::polynomial::characteristic_polynomial) is this value up to
/// the sign `(-1)^n`. For the method see the
/// [Bareiss algorithm](https://en.wikipedia.org/wiki/Bareiss_algorithm).
///
/// # Errors
/// [`Error::Length`] when `a` does not have `n * n` items or `work` has fewer, and
/// [`Error::Overflow`] when a product of two minors does not fit in `i128`.
///
/// # References
///
/// - Method: `docs/methods/determinant.md#determinant`.
/// - Work bareiss1968 (algorithm, locator missing, read none).
///
/// # Examples
/// ```
/// use ricemath_linalg_small::determinant::determinant;
/// let mut work = [0; 4];
/// assert_eq!(determinant(&[3, 8, 4, 6], 2, &mut work), Ok(-14));
/// ```
pub fn determinant(a: &[i64], n: usize, work: &mut [i128]) -> Result<i128, Error> {
    let size = n.checked_mul(n).ok_or(OVERFLOW)?;
    if a.len() != size {
        return Err(Error::Length {
            name: "a",
            expected: size,
            found: a.len(),
        });
    }
    let found = work.len();
    let m = work.get_mut(..size).ok_or(Error::Length {
        name: "work",
        expected: size,
        found,
    })?;
    for (to, &from) in m.iter_mut().zip(a) {
        *to = i128::from(from);
    }
    if n == 0 {
        return Ok(1);
    }
    let mut negative = false;
    let mut previous = 1_i128;
    let mut rest = m;
    // Each pass takes the pivot row from the front of `rest`; the first `k` columns are done.
    for k in 0..n {
        let Some(row) = rest
            .chunks_exact(n)
            .position(|r| r.get(k).is_some_and(|&x| x != 0))
        else {
            return Ok(0);
        };
        if row > 0 {
            let (first, others) = rest.split_at_mut(n);
            if let Some(other) = others.chunks_exact_mut(n).nth(row - 1) {
                first.swap_with_slice(other);
            }
            negative = !negative;
        }
        let (pivot_row, others) = rest.split_at_mut(n);
        let pivot = pivot_row.get(k).copied().unwrap_or(0);
        for r in others.chunks_exact_mut(n) {
            eliminate(r, pivot_row, k, pivot, previous)?;
        }
        previous = pivot;
        rest = others;
    }
    if negative {
        previous.checked_neg().ok_or(OVERFLOW)
    } else {
        Ok(previous)
    }
}

/// One Bareiss step on one row: `r[j] = (r[j] pivot - r[k] p[j]) / previous` for `j > k`.
fn eliminate(
    r: &mut [i128],
    pivot_row: &[i128],
    k: usize,
    pivot: i128,
    previous: i128,
) -> Result<(), Error> {
    let factor = r.get(k).copied().unwrap_or(0);
    for (x, &p) in r.iter_mut().zip(pivot_row).skip(k + 1) {
        let left = x.checked_mul(pivot).ok_or(OVERFLOW)?;
        let right = factor.checked_mul(p).ok_or(OVERFLOW)?;
        let sum = left.checked_sub(right).ok_or(OVERFLOW)?;
        *x = sum.checked_div(previous).ok_or(OVERFLOW)?;
    }
    Ok(())
}
