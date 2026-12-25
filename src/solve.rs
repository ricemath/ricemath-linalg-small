//! The exact solution of a linear system and the adjugate matrix.

use crate::Error;

const SOLVE: Error = Error::Overflow { function: "solve" };
const ADJUGATE: Error = Error::Overflow {
    function: "adjugate",
};

/// The exact solution of the linear system `A x = b` for the `n` by `n` matrix `a` (row by row).
/// Use it when the answers must be exact fractions, not rounded decimals. The method is the
/// fraction-free Gauss-Jordan elimination of the matrix with the right side added.
///
/// The numerators of `x` go to `out[..n]`. The result is the common denominator: it is above 0
/// and the numerators and the denominator have no common factor, so `x[i] = out[i] / denominator`.
/// For `n = 0` the result is 1.
///
/// `work` holds at least `n * (n + 1)` items; its content after the call has no meaning.
/// `out` has at least `n` items. When the function returns an error, `out` is unchanged.
///
/// # How it fits
/// The elimination is close to the one in [`determinant`](crate::determinant::determinant). For a
/// matrix that is not square, or a system with no single answer, use [`rref`](crate::rref) or
/// [`rank`](crate::rank). The inverse of `a` is [`adjugate`] divided by the determinant. For the
/// method see [Gaussian elimination](https://en.wikipedia.org/wiki/Gaussian_elimination).
///
/// # Errors
/// [`Error::Length`] when `a` does not have `n * n` items, `b` does not have `n` items, `work`
/// has fewer than `n * (n + 1)` or `out` has fewer than `n`. [`Error::Singular`] when the
/// determinant of `a` is 0. [`Error::Overflow`] when an exact intermediate value does not fit
/// in `i128`.
///
/// # References
///
/// - Method: `docs/methods/solve.md#solve`.
/// - Work bareiss1968 (algorithm, locator missing, read none).
///
/// # Examples
/// ```
/// use ricemath_linalg_small::solve::solve;
/// let mut work = [0; 6];
/// let mut out = [0; 2];
/// // 3x + 8y = -14 and 4x + 6y = 3 give x = 108/14 and y = -65/14.
/// assert_eq!(solve(&[3, 8, 4, 6], 2, &[-14, 3], &mut work, &mut out), Ok(14));
/// assert_eq!(out, [108, -65]);
/// ```
pub fn solve(
    a: &[i64],
    n: usize,
    b: &[i64],
    work: &mut [i128],
    out: &mut [i128],
) -> Result<i128, Error> {
    let size = n.checked_mul(n).ok_or(SOLVE)?;
    let w = n.checked_add(1).ok_or(SOLVE)?;
    let total = n.checked_mul(w).ok_or(SOLVE)?;
    check("a", a.len() == size, size, a.len())?;
    check("b", b.len() == n, n, b.len())?;
    check("work", work.len() >= total, total, work.len())?;
    check("out", out.len() >= n, n, out.len())?;
    if n == 0 {
        return Ok(1);
    }
    let m = work.get_mut(..total).ok_or(SOLVE)?;
    for ((row, source), &r) in m.chunks_exact_mut(w).zip(a.chunks_exact(n)).zip(b) {
        for (to, &from) in row.iter_mut().zip(source) {
            *to = i128::from(from);
        }
        if let Some(last) = row.get_mut(n) {
            *last = i128::from(r);
        }
    }
    let mut previous = 1_i128;
    for k in 0..n {
        let pivot = bring_pivot(m, w, k)?;
        let (head, tail) = m.split_at_mut(k * w);
        let (pivot_row, after) = tail.split_at_mut(w);
        for row in head.chunks_exact_mut(w).chain(after.chunks_exact_mut(w)) {
            eliminate(row, pivot_row, k, pivot, previous, SOLVE)?;
        }
        previous = pivot;
    }
    // Now every diagonal item is the determinant and the last column holds the numerators.
    let mut divisor = previous.unsigned_abs();
    for row in m.chunks_exact(w) {
        divisor = gcd(divisor, row.get(n).copied().unwrap_or(0).unsigned_abs());
    }
    let divisor = i128::try_from(divisor).map_err(|_| SOLVE)?;
    let sign = if previous < 0 { -1 } else { 1 };
    for row in m.chunks_exact_mut(w) {
        if let Some(x) = row.get_mut(n) {
            *x = (*x / divisor).checked_mul(sign).ok_or(SOLVE)?;
        }
    }
    for (to, row) in out.iter_mut().zip(m.chunks_exact(w)) {
        *to = row.get(n).copied().unwrap_or(0);
    }
    (previous / divisor).checked_mul(sign).ok_or(SOLVE)
}

/// The adjugate (the transpose of the matrix of cofactors) of the `n` by `n` matrix `a`. Use it
/// to write the inverse of a matrix as whole numbers over one determinant. It goes in
/// `out` row by row, so that `a * adjugate(a)` is the determinant times the identity. It
/// exists for a singular matrix too. The adjugate of a 1 by 1 matrix is 1, and the adjugate of
/// the 0 by 0 matrix has no items.
///
/// `work` holds at least `n * n` items; its content after the call has no meaning. `out` has
/// at least `n * n` items. When the function returns an error, `out` has no meaning.
///
/// # How it fits
/// To solve one system, use [`solve`]: it costs less. The adjugate times `a` gives the
/// [`determinant`](crate::determinant::determinant) on the diagonal. For the idea see the
/// [adjugate matrix](https://en.wikipedia.org/wiki/Adjugate_matrix).
///
/// # Errors
/// [`Error::Length`] when `a` does not have `n * n` items or `work` or `out` has fewer than
/// `n * n`. [`Error::Overflow`] when an exact intermediate value does not fit in `i128`.
///
/// # References
///
/// - Method: `docs/methods/solve.md#adjugate`.
///
/// # Examples
/// ```
/// use ricemath_linalg_small::solve::adjugate;
/// let mut work = [0; 4];
/// let mut out = [0; 4];
/// assert_eq!(adjugate(&[3, 8, 4, 6], 2, &mut work, &mut out), Ok(()));
/// assert_eq!(out, [6, -8, -4, 3]);
/// ```
pub fn adjugate(a: &[i64], n: usize, work: &mut [i128], out: &mut [i128]) -> Result<(), Error> {
    let size = n.checked_mul(n).ok_or(ADJUGATE)?;
    check("a", a.len() == size, size, a.len())?;
    check("work", work.len() >= size, size, work.len())?;
    check("out", out.len() >= size, size, out.len())?;
    let Some(last) = n.checked_sub(1) else {
        return Ok(());
    };
    let minor = work.get_mut(..last * last).ok_or(ADJUGATE)?;
    for (index, to) in out.iter_mut().take(size).enumerate() {
        let (i, j) = (index / n, index % n);
        // The cofactor of the item in row `j` and column `i`.
        let rows = a.chunks_exact(n).enumerate().filter(|&(r, _)| r != j);
        let items = rows.flat_map(|(_, row)| {
            row.iter()
                .enumerate()
                .filter(|&(c, _)| c != i)
                .map(|(_, &x)| x)
        });
        for (slot, x) in minor.iter_mut().zip(items) {
            *slot = i128::from(x);
        }
        let d = determinant_in_place(minor, last)?;
        *to = if (i + j) % 2 == 1 {
            d.checked_neg().ok_or(ADJUGATE)?
        } else {
            d
        };
    }
    Ok(())
}

/// An error for a slice with a wrong length when `good` is false.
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

/// The greatest common divisor.
fn gcd(mut a: u128, mut b: u128) -> u128 {
    while b != 0 {
        (a, b) = (b, a % b);
    }
    a
}

/// Moves a row with a non-zero item in column `k` to row `k` (from row `k` down) and gives
/// that item.
fn bring_pivot(m: &mut [i128], w: usize, k: usize) -> Result<i128, Error> {
    let (_, rest) = m.split_at_mut(k * w);
    let Some(row) = rest
        .chunks_exact(w)
        .position(|r| r.get(k).is_some_and(|&x| x != 0))
    else {
        return Err(Error::Singular);
    };
    let (first, others) = rest.split_at_mut(w);
    if row > 0 {
        if let Some(other) = others.chunks_exact_mut(w).nth(row - 1) {
            first.swap_with_slice(other);
        }
    }
    Ok(first.get(k).copied().unwrap_or(0))
}

/// One fraction-free step on one row: `r[j] = (r[j] pivot - r[k] p[j]) / previous`.
fn eliminate(
    r: &mut [i128],
    pivot_row: &[i128],
    k: usize,
    pivot: i128,
    previous: i128,
    overflow: Error,
) -> Result<(), Error> {
    let factor = r.get(k).copied().unwrap_or(0);
    for (x, &p) in r.iter_mut().zip(pivot_row) {
        let left = x.checked_mul(pivot).ok_or(overflow)?;
        let right = factor.checked_mul(p).ok_or(overflow)?;
        let sum = left.checked_sub(right).ok_or(overflow)?;
        *x = sum.checked_div(previous).ok_or(overflow)?;
    }
    Ok(())
}

/// The determinant of the `n` by `n` matrix `m` by Bareiss elimination; `m` is destroyed.
fn determinant_in_place(m: &mut [i128], n: usize) -> Result<i128, Error> {
    if n == 0 {
        return Ok(1);
    }
    let mut negative = false;
    let mut previous = 1_i128;
    let mut rest = m;
    for k in 0..n {
        let Some(row) = rest
            .chunks_exact(n)
            .position(|r| r.get(k).is_some_and(|&x| x != 0))
        else {
            return Ok(0);
        };
        let (pivot_row, others) = rest.split_at_mut(n);
        if row > 0 {
            if let Some(other) = others.chunks_exact_mut(n).nth(row - 1) {
                pivot_row.swap_with_slice(other);
            }
            negative = !negative;
        }
        let pivot = pivot_row.get(k).copied().unwrap_or(0);
        for r in others.chunks_exact_mut(n) {
            let factor = r.get(k).copied().unwrap_or(0);
            for (x, &p) in r.iter_mut().zip(pivot_row.iter()).skip(k + 1) {
                let left = x.checked_mul(pivot).ok_or(ADJUGATE)?;
                let right = factor.checked_mul(p).ok_or(ADJUGATE)?;
                let sum = left.checked_sub(right).ok_or(ADJUGATE)?;
                *x = sum.checked_div(previous).ok_or(ADJUGATE)?;
            }
        }
        previous = pivot;
        rest = others;
    }
    if negative {
        previous.checked_neg().ok_or(ADJUGATE)
    } else {
        Ok(previous)
    }
}
