//! The exact characteristic polynomial of an integer matrix.

use crate::Error;

const OVERFLOW: Error = Error::Overflow {
    function: "characteristic_polynomial",
};

/// The coefficients of the characteristic polynomial `det(x I - A)` of the `n` by `n` matrix `a`
/// (row by row), highest power first. Use it to find the eigenvalues of a matrix: they are the
/// roots of this polynomial. The method is that of Faddeev and `LeVerrier`. Every division by `k`
/// is exact.
///
/// `work` holds at least `2 * n * n` items; its content after the call has no meaning. `out`
/// holds at least `n + 1` items; the call writes the first `n + 1`. The first one is 1. For the
/// 0 by 0 matrix the polynomial is 1. After an error the content of `out` has no meaning.
///
/// # How it fits
/// The last coefficient is [`determinant`](crate::determinant::determinant) up to the sign
/// `(-1)^n`, and the second one is minus the trace. This crate does not find the roots. For the
/// method see the
/// [Faddeev-LeVerrier algorithm](https://en.wikipedia.org/wiki/Faddeev%E2%80%93LeVerrier_algorithm).
///
/// # Errors
/// [`Error::Length`] when `a` does not have `n * n` items, `work` has fewer than `2 * n * n`
/// or `out` has fewer than `n + 1`, and [`Error::Overflow`] when a product, a sum or a
/// coefficient does not fit in `i128`.
///
/// # References
///
/// - Method: `docs/methods/polynomial.md#characteristic_polynomial`.
///
/// # Examples
/// ```
/// use ricemath_linalg_small::polynomial::characteristic_polynomial;
/// let mut work = [0; 8];
/// let mut out = [0; 3];
/// characteristic_polynomial(&[3, 8, 4, 6], 2, &mut work, &mut out).unwrap();
/// assert_eq!(out, [1, -9, -14]);
/// ```
pub fn characteristic_polynomial(
    a: &[i64],
    n: usize,
    work: &mut [i128],
    out: &mut [i128],
) -> Result<(), Error> {
    let size = n.checked_mul(n).ok_or(OVERFLOW)?;
    let double = size.checked_mul(2).ok_or(OVERFLOW)?;
    if a.len() != size {
        return Err(Error::Length {
            name: "a",
            expected: size,
            found: a.len(),
        });
    }
    let found = work.len();
    let (m, p) = work
        .get_mut(..double)
        .ok_or(Error::Length {
            name: "work",
            expected: double,
            found,
        })?
        .split_at_mut(size);
    let found = out.len();
    let out = out.get_mut(..=n).ok_or(Error::Length {
        name: "out",
        expected: n.saturating_add(1),
        found,
    })?;
    out.fill(0);
    if let Some(first) = out.first_mut() {
        *first = 1;
    }
    if n == 0 {
        return Ok(());
    }
    // M = identity.
    m.fill(0);
    for (i, row) in m.chunks_exact_mut(n).enumerate() {
        if let Some(x) = row.get_mut(i) {
            *x = 1;
        }
    }
    for k in 1..=n {
        multiply(a, m, p, n)?;
        let mut trace = 0_i128;
        for (i, row) in p.chunks_exact(n).enumerate() {
            let d = row.get(i).copied().unwrap_or(0);
            trace = trace.checked_add(d).ok_or(OVERFLOW)?;
        }
        let k128 = i128::try_from(k).map_err(|_| OVERFLOW)?;
        let c = trace
            .checked_neg()
            .ok_or(OVERFLOW)?
            .checked_div(k128)
            .ok_or(OVERFLOW)?;
        if let Some(x) = out.get_mut(k) {
            *x = c;
        }
        if k < n {
            m.copy_from_slice(p);
            for (i, row) in m.chunks_exact_mut(n).enumerate() {
                if let Some(x) = row.get_mut(i) {
                    *x = x.checked_add(c).ok_or(OVERFLOW)?;
                }
            }
        }
    }
    Ok(())
}

/// `p = a m` for `n` by `n` matrices (`n` above 0), with overflow checks.
fn multiply(a: &[i64], m: &[i128], p: &mut [i128], n: usize) -> Result<(), Error> {
    for (arow, prow) in a.chunks_exact(n).zip(p.chunks_exact_mut(n)) {
        prow.fill(0);
        for (&aik, mrow) in arow.iter().zip(m.chunks_exact(n)) {
            let aik = i128::from(aik);
            for (x, &y) in prow.iter_mut().zip(mrow) {
                let product = aik.checked_mul(y).ok_or(OVERFLOW)?;
                *x = x.checked_add(product).ok_or(OVERFLOW)?;
            }
        }
    }
    Ok(())
}
