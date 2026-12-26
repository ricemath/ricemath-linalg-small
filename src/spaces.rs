//! Exact null space, column space, row space, general solution and least squares.
//!
//! All results are exact fractions ([`Fraction`]) or integers. There are no floating-point forms and
//! no uncertainty forms: the gain of this crate is the exact result. The caller gives the work
//! memory. Matrices are stored row by row; basis vectors are stored one after another.

use crate::Error;
use crate::echelon::{Fraction, difference, product, ratio, reduce_in_place, rref, sum};
use crate::solve::solve;

const SPACES: Error = Error::Overflow { function: "spaces" };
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

fn gcd(mut a: u128, mut b: u128) -> u128 {
    while b != 0 {
        (a, b) = (b, a % b);
    }
    a
}

/// The column of the first non-zero item of the first `ncols` items of `row`.
fn pivot_col(row: &[Fraction], ncols: usize) -> Option<usize> {
    row.iter().take(ncols).position(|x| x.numer() != 0)
}

/// The pivot row (below `rank`) whose pivot is in column `col`.
fn pivot_row_of(
    m: &[Fraction],
    stride: usize,
    ncols: usize,
    rank: usize,
    col: usize,
) -> Option<usize> {
    (0..rank).find(|&i| {
        m.get(i * stride..)
            .is_some_and(|row| pivot_col(row, ncols) == Some(col))
    })
}

/// Entry `k` of the null space vector of free column `f`.
fn null_entry(
    m: &[Fraction],
    stride: usize,
    ncols: usize,
    rank: usize,
    f: usize,
    k: usize,
) -> Result<Fraction, Error> {
    if k == f {
        return Ok(ONE);
    }
    match pivot_row_of(m, stride, ncols, rank, k) {
        Some(i) => {
            let x = m.get(i * stride + f).copied().ok_or(SPACES)?;
            ratio(x.numer().checked_neg().ok_or(SPACES)?, x.denom())
        }
        None => Ok(Fraction::ZERO),
    }
}

/// Write the null space basis of a reduced matrix. Gives the number of vectors.
fn null_basis(
    m: &[Fraction],
    stride: usize,
    ncols: usize,
    rank: usize,
    out: &mut [Fraction],
) -> Result<usize, Error> {
    let nullity = ncols - rank;
    let need = nullity.checked_mul(ncols).ok_or(SPACES)?;
    if out.len() < need {
        return Err(length("out", need, out.len()));
    }
    let free = (0..ncols).filter(|&f| pivot_row_of(m, stride, ncols, rank, f).is_none());
    for (v, f) in free.enumerate() {
        for k in 0..ncols {
            *out.get_mut(v * ncols + k).ok_or(SPACES)? = null_entry(m, stride, ncols, rank, f, k)?;
        }
    }
    Ok(nullity)
}

fn check_matrix(a: &[i64], rows: usize, columns: usize, work_len: usize) -> Result<usize, Error> {
    if rows == 0 || columns == 0 {
        return Err(empty("a"));
    }
    let size = rows.checked_mul(columns).ok_or(SPACES)?;
    if a.len() != size {
        return Err(length("a", size, a.len()));
    }
    if work_len < size {
        return Err(length("work", size, work_len));
    }
    Ok(size)
}

/// A basis of the null space of the `rows` by `columns` matrix `a`: one vector for each free
/// column `f`, with 1 at `f`, `-R[i][f]` at the pivot column of pivot row `i` and 0 elsewhere.
/// The vectors go to `out`, `columns` items each. Gives the number of vectors (the nullity).
/// `work` holds at least `rows * columns` items, `out` at least `nullity * columns`.
///
/// # Errors
/// [`Error::InvalidInput`] for an empty matrix. [`Error::Length`] for wrong lengths.
/// [`Error::Overflow`] when a value does not fit in `i128`.
///
/// # Arithmetic
///
/// Exact integer; no float: the result is exact integer or fraction arithmetic (exact integer; no float).
///
/// # References
///
/// - Method: `docs/methods/spaces.md#nullspace`.
///
/// # Examples
/// ```
/// use ricemath_linalg_small::{Fraction, spaces::nullspace};
/// let z = Fraction::ZERO;
/// let (mut work, mut out) = ([z; 6], [z; 6]);
/// assert_eq!(nullspace(&[1, 2, 3, 2, 4, 6], 2, 3, &mut work, &mut out), Ok(2));
/// assert_eq!(out[0].numer(), -2);
/// ```
pub fn nullspace(
    a: &[i64],
    rows: usize,
    columns: usize,
    work: &mut [Fraction],
    out: &mut [Fraction],
) -> Result<usize, Error> {
    let size = check_matrix(a, rows, columns, work.len())?;
    let rank = rref(a, rows, columns, work)?;
    let m = work.get(..size).ok_or(SPACES)?;
    null_basis(m, columns, columns, rank, out)
}

/// The null space basis of `a` with whole numbers: each vector times the least common multiple
/// of its denominators, divided by the greatest common divisor of its entries. The entry at the
/// free column is positive. Gives the number of vectors.
///
/// # Errors
/// As [`nullspace`].
///
/// # Arithmetic
///
/// Exact integer; no float: the result is exact integer or fraction arithmetic (exact integer; no float).
///
/// # References
///
/// - Method: `docs/methods/spaces.md#nullspace_integer`.
///
/// # Examples
/// ```
/// use ricemath_linalg_small::{Fraction, spaces::nullspace_integer};
/// let z = Fraction::ZERO;
/// let (mut work, mut out) = ([z; 4], [0_i128; 4]);
/// assert_eq!(nullspace_integer(&[2, 4, 1, 2], 2, 2, &mut work, &mut out), Ok(1));
/// assert_eq!(out[..2], [-2, 1]);
/// ```
pub fn nullspace_integer(
    a: &[i64],
    rows: usize,
    columns: usize,
    work: &mut [Fraction],
    out: &mut [i128],
) -> Result<usize, Error> {
    let size = check_matrix(a, rows, columns, work.len())?;
    let rank = rref(a, rows, columns, work)?;
    let m = work.get(..size).ok_or(SPACES)?;
    let nullity = columns - rank;
    let need = nullity.checked_mul(columns).ok_or(SPACES)?;
    if out.len() < need {
        return Err(length("out", need, out.len()));
    }
    let free = (0..columns).filter(|&f| pivot_row_of(m, columns, columns, rank, f).is_none());
    for (v, f) in free.enumerate() {
        let mut lcm = 1_u128;
        for k in 0..columns {
            let d = null_entry(m, columns, columns, rank, f, k)?
                .denom()
                .unsigned_abs();
            lcm = (lcm / gcd(lcm, d)).checked_mul(d).ok_or(SPACES)?;
        }
        let lcm = i128::try_from(lcm).map_err(|_| SPACES)?;
        let mut g = 0_u128;
        for k in 0..columns {
            let e = null_entry(m, columns, columns, rank, f, k)?;
            let x = e.numer().checked_mul(lcm / e.denom()).ok_or(SPACES)?;
            g = gcd(g, x.unsigned_abs());
            *out.get_mut(v * columns + k).ok_or(SPACES)? = x;
        }
        let g = i128::try_from(g).map_err(|_| SPACES)?;
        for x in out.iter_mut().skip(v * columns).take(columns) {
            *x /= g;
        }
    }
    Ok(nullity)
}

/// A basis of the column space of `a`: the pivot columns of `a` itself, each stored as `rows`
/// items one after another in `out`. Gives the number of vectors (the rank). `work` holds at
/// least `rows * columns` items, `out` at least `rank * rows`.
///
/// # Errors
/// As [`nullspace`].
///
/// # Arithmetic
///
/// Exact integer; no float: the result is exact integer or fraction arithmetic (exact integer; no float).
///
/// # References
///
/// - Method: `docs/methods/spaces.md#column_space`.
///
/// # Examples
/// ```
/// use ricemath_linalg_small::{Fraction, spaces::column_space};
/// let z = Fraction::ZERO;
/// let (mut work, mut out) = ([z; 6], [0; 6]);
/// assert_eq!(column_space(&[1, 2, 3, 2, 4, 6], 2, 3, &mut work, &mut out), Ok(1));
/// assert_eq!(out[..2], [1, 2]);
/// ```
pub fn column_space(
    a: &[i64],
    rows: usize,
    columns: usize,
    work: &mut [Fraction],
    out: &mut [i64],
) -> Result<usize, Error> {
    let size = check_matrix(a, rows, columns, work.len())?;
    let rank = rref(a, rows, columns, work)?;
    let m = work.get(..size).ok_or(SPACES)?;
    let need = rank.checked_mul(rows).ok_or(SPACES)?;
    if out.len() < need {
        return Err(length("out", need, out.len()));
    }
    for i in 0..rank {
        let c = m
            .get(i * columns..)
            .and_then(|r| pivot_col(r, columns))
            .ok_or(SPACES)?;
        for r in 0..rows {
            *out.get_mut(i * rows + r).ok_or(SPACES)? =
                a.get(r * columns + c).copied().ok_or(SPACES)?;
        }
    }
    Ok(rank)
}

/// A basis of the row space of `a`: the non-zero rows of the reduced row echelon form, stored
/// `columns` items each. Gives the rank. `work` holds at least `rows * columns` items, `out` at
/// least `rank * columns`.
///
/// # Errors
/// As [`nullspace`].
///
/// # Arithmetic
///
/// Exact integer; no float: the result is exact integer or fraction arithmetic (exact integer; no float).
///
/// # References
///
/// - Method: `docs/methods/spaces.md#row_space`.
///
/// # Examples
/// ```
/// use ricemath_linalg_small::{Fraction, spaces::row_space};
/// let z = Fraction::ZERO;
/// let (mut work, mut out) = ([z; 6], [z; 6]);
/// assert_eq!(row_space(&[2, 4, 6, 1, 2, 3], 2, 3, &mut work, &mut out), Ok(1));
/// assert_eq!(out[2].numer(), 3);
/// ```
pub fn row_space(
    a: &[i64],
    rows: usize,
    columns: usize,
    work: &mut [Fraction],
    out: &mut [Fraction],
) -> Result<usize, Error> {
    let size = check_matrix(a, rows, columns, work.len())?;
    let rank = rref(a, rows, columns, work)?;
    let m = work.get(..size).ok_or(SPACES)?;
    let need = rank * columns;
    if out.len() < need {
        return Err(length("out", need, out.len()));
    }
    out.get_mut(..need)
        .ok_or(SPACES)?
        .copy_from_slice(m.get(..need).ok_or(SPACES)?);
    Ok(rank)
}

/// The rank and the nullity (`columns - rank`) of `a`. `work` holds at least `rows * columns`
/// items. An empty matrix has rank 0 and nullity `columns`.
///
/// # Errors
/// As [`rank`](crate::rank).
///
/// # Arithmetic
///
/// Exact integer; no float: the result is exact integer or fraction arithmetic (exact integer; no float).
///
/// # References
///
/// - Method: `docs/methods/spaces.md#rank_nullity`.
///
/// # Examples
/// ```
/// use ricemath_linalg_small::spaces::rank_nullity;
/// let mut work = [0; 6];
/// assert_eq!(rank_nullity(&[1, 2, 3, 2, 4, 6], 2, 3, &mut work), Ok((1, 2)));
/// ```
pub fn rank_nullity(
    a: &[i64],
    rows: usize,
    columns: usize,
    work: &mut [i128],
) -> Result<(usize, usize), Error> {
    let r = crate::rank(a, rows, columns, work)?;
    Ok((r, columns - r))
}

/// The result of [`solve_general`].
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum GeneralSolution {
    /// A row `(0 ... 0 | c)` with `c != 0`: no solution.
    Inconsistent,
    /// Solutions exist: `particular` and `nullity` basis vectors were written.
    Solution {
        /// The number of vectors of the null space basis.
        nullity: usize,
    },
}

/// The general solution of `A x = b`: a particular solution (free unknowns 0) in `particular`
/// (`columns` items) and the null space basis in `out` (`nullity * columns` items). `work`
/// holds at least `rows * (columns + 1)` items.
///
/// # Errors
/// [`Error::InvalidInput`] for an empty matrix. [`Error::Length`] for wrong lengths.
/// [`Error::Overflow`] when a value does not fit in `i128`.
///
/// # Arithmetic
///
/// Exact integer; no float: the result is exact integer or fraction arithmetic (exact integer; no float).
///
/// # References
///
/// - Method: `docs/methods/spaces.md#solve_general`.
///
/// # Examples
/// ```
/// use ricemath_linalg_small::{Fraction, spaces::{GeneralSolution, solve_general}};
/// let z = Fraction::ZERO;
/// let (mut work, mut p, mut basis) = ([z; 8], [z; 3], [z; 6]);
/// let got = solve_general(&[1, 2, 3, 2, 4, 6], 2, 3, &[6, 12], &mut work, &mut p, &mut basis);
/// assert_eq!(got, Ok(GeneralSolution::Solution { nullity: 2 }));
/// assert_eq!(p[0].numer(), 6);
/// ```
pub fn solve_general(
    a: &[i64],
    rows: usize,
    columns: usize,
    b: &[i64],
    work: &mut [Fraction],
    particular: &mut [Fraction],
    out: &mut [Fraction],
) -> Result<GeneralSolution, Error> {
    if rows == 0 || columns == 0 {
        return Err(empty("a"));
    }
    let size = rows.checked_mul(columns).ok_or(SPACES)?;
    let w = columns.checked_add(1).ok_or(SPACES)?;
    let total = rows.checked_mul(w).ok_or(SPACES)?;
    if a.len() != size {
        return Err(length("a", size, a.len()));
    }
    if b.len() != rows {
        return Err(length("b", rows, b.len()));
    }
    if work.len() < total {
        return Err(length("work", total, work.len()));
    }
    if particular.len() < columns {
        return Err(length("particular", columns, particular.len()));
    }
    let m = work.get_mut(..total).ok_or(SPACES)?;
    for (i, row) in m.chunks_exact_mut(w).enumerate() {
        for (j, to) in row.iter_mut().enumerate() {
            let x = if j < columns {
                a.get(i * columns + j)
            } else {
                b.get(i)
            };
            *to = int(x.copied().ok_or(SPACES)?);
        }
    }
    let rank = reduce_in_place(m, rows, w)?;
    let consistent =
        (0..rank).all(|i| m.get(i * w..).and_then(|r| pivot_col(r, w)) != Some(columns));
    if !consistent {
        return Ok(GeneralSolution::Inconsistent);
    }
    for (j, to) in particular.iter_mut().take(columns).enumerate() {
        *to = match pivot_row_of(m, w, columns, rank, j) {
            Some(i) => m.get(i * w + columns).copied().ok_or(SPACES)?,
            None => Fraction::ZERO,
        };
    }
    let nullity = null_basis(m, w, columns, rank, out)?;
    Ok(GeneralSolution::Solution { nullity })
}

/// The exact least-squares solution of `A x = b`: it solves the normal equations `A'A x = A'b`.
/// `A` has `rows` rows and `columns` columns and needs full column rank. `gram` holds at least
/// `columns * columns + columns` items, `work` at least `columns * (columns + 2)`, `out` at
/// least `columns`.
///
/// # Errors
/// [`Error::InvalidInput`] for an empty matrix. [`Error::Length`] for wrong lengths.
/// [`Error::RankDeficient`] when `A` has no full column rank. [`Error::Overflow`] when a value
/// does not fit (the normal matrix must fit in `i64`).
///
/// # Arithmetic
///
/// Exact integer; no float: the result is exact integer or fraction arithmetic (exact integer; no float).
///
/// # References
///
/// - Method: `docs/methods/spaces.md#least_squares_exact`.
///
/// # Examples
/// ```
/// use ricemath_linalg_small::{Fraction, spaces::least_squares_exact};
/// let z = Fraction::ZERO;
/// let (mut gram, mut work, mut out) = ([0; 6], [0; 8], [z; 2]);
/// let a = [1, 0, 1, 1, 1, 2];
/// assert_eq!(least_squares_exact(&a, 3, 2, &[1, 2, 4], &mut gram, &mut work, &mut out), Ok(()));
/// assert_eq!(out[0], Fraction::new(5, 6).unwrap());
/// ```
pub fn least_squares_exact(
    a: &[i64],
    rows: usize,
    columns: usize,
    b: &[i64],
    gram: &mut [i64],
    work: &mut [i128],
    out: &mut [Fraction],
) -> Result<(), Error> {
    if rows == 0 || columns == 0 {
        return Err(empty("a"));
    }
    let size = rows.checked_mul(columns).ok_or(SPACES)?;
    let c2 = columns.checked_mul(columns).ok_or(SPACES)?;
    let (gram_need, work_need) = (
        c2 + columns,
        columns.checked_mul(columns + 2).ok_or(SPACES)?,
    );
    if a.len() != size {
        return Err(length("a", size, a.len()));
    }
    if b.len() != rows {
        return Err(length("b", rows, b.len()));
    }
    if gram.len() < gram_need {
        return Err(length("gram", gram_need, gram.len()));
    }
    if work.len() < work_need {
        return Err(length("work", work_need, work.len()));
    }
    if out.len() < columns {
        return Err(length("out", columns, out.len()));
    }
    if rows < columns {
        return Err(Error::RankDeficient);
    }
    let at = |r: usize, c: usize| a.get(r * columns + c).map_or(0, |&x| i128::from(x));
    for i in 0..columns {
        for j in 0..=columns {
            let mut acc = 0_i128;
            for r in 0..rows {
                let y = if j < columns {
                    at(r, j)
                } else {
                    b.get(r).map_or(0, |&x| i128::from(x))
                };
                acc = acc
                    .checked_add(at(r, i).checked_mul(y).ok_or(SPACES)?)
                    .ok_or(SPACES)?;
            }
            let slot = if j < columns { i * columns + j } else { c2 + i };
            *gram.get_mut(slot).ok_or(SPACES)? = i64::try_from(acc).map_err(|_| SPACES)?;
        }
    }
    let (g, rhs) = gram.split_at(c2);
    let (sw, num) = work.split_at_mut(columns * (columns + 1));
    let den = match solve(g, columns, rhs.get(..columns).ok_or(SPACES)?, sw, num) {
        Err(Error::Singular) => return Err(Error::RankDeficient),
        other => other?,
    };
    for (to, &x) in out.iter_mut().zip(num.iter()).take(columns) {
        *to = ratio(x, den)?;
    }
    Ok(())
}

/// The residual `b - A x` in `out` (`rows` items) and its squared norm, exactly.
///
/// # Errors
/// [`Error::Length`] for wrong lengths, [`Error::Overflow`] when a value does not fit in `i128`.
///
/// # Arithmetic
///
/// Exact integer; no float: the result is exact integer or fraction arithmetic (exact integer; no float).
///
/// # References
///
/// - Method: `docs/methods/spaces.md#residual_exact`.
///
/// # Examples
/// ```
/// use ricemath_linalg_small::{Fraction, spaces::residual_exact};
/// let z = Fraction::ZERO;
/// let x = [Fraction::new(5, 6).unwrap(), Fraction::new(3, 2).unwrap()];
/// let mut out = [z; 3];
/// let norm = residual_exact(&[1, 0, 1, 1, 1, 2], 3, 2, &[1, 2, 4], &x, &mut out);
/// assert_eq!(norm, Ok(Fraction::new(1, 6).unwrap()));
/// ```
pub fn residual_exact(
    a: &[i64],
    rows: usize,
    columns: usize,
    b: &[i64],
    x: &[Fraction],
    out: &mut [Fraction],
) -> Result<Fraction, Error> {
    let size = rows.checked_mul(columns).ok_or(SPACES)?;
    if a.len() != size {
        return Err(length("a", size, a.len()));
    }
    if b.len() != rows {
        return Err(length("b", rows, b.len()));
    }
    if x.len() != columns {
        return Err(length("x", columns, x.len()));
    }
    if out.len() < rows {
        return Err(length("out", rows, out.len()));
    }
    let mut norm = Fraction::ZERO;
    for (i, to) in out.iter_mut().take(rows).enumerate() {
        let mut r = int(b.get(i).copied().ok_or(SPACES)?);
        for (j, &xj) in x.iter().enumerate() {
            let aij = int(a.get(i * columns + j).copied().ok_or(SPACES)?);
            r = difference(r, product(aij, xj, false)?)?;
        }
        norm = sum(norm, product(r, r, false)?)?;
        *to = r;
    }
    Ok(norm)
}

/// The projection matrix `A (A'A)^-1 A'` onto the column space of `a` (`rows` by `rows`, in
/// `out`). `a` needs full column rank. `gram` holds at least `columns * columns` items, `work`
/// at least `3 * columns * columns + rows * columns`, `out` at least `rows * rows`.
///
/// # Errors
/// [`Error::InvalidInput`] for an empty matrix. [`Error::Length`] for wrong lengths.
/// [`Error::RankDeficient`] when `a` has no full column rank. [`Error::Overflow`] when a value
/// does not fit.
///
/// # Arithmetic
///
/// Exact integer; no float: the result is exact integer or fraction arithmetic (exact integer; no float).
///
/// # References
///
/// - Method: `docs/methods/spaces.md#projection_matrix`.
///
/// # Examples
/// ```
/// use ricemath_linalg_small::{Fraction, spaces::projection_matrix};
/// let z = Fraction::ZERO;
/// let (mut gram, mut work, mut out) = ([0; 1], [z; 5], [z; 4]);
/// assert_eq!(projection_matrix(&[1, 1], 2, 1, &mut gram, &mut work, &mut out), Ok(()));
/// assert_eq!(out[0], Fraction::new(1, 2).unwrap());
/// ```
pub fn projection_matrix(
    a: &[i64],
    rows: usize,
    columns: usize,
    gram: &mut [i64],
    work: &mut [Fraction],
    out: &mut [Fraction],
) -> Result<(), Error> {
    if rows == 0 || columns == 0 {
        return Err(empty("a"));
    }
    let size = rows.checked_mul(columns).ok_or(SPACES)?;
    let c2 = columns.checked_mul(columns).ok_or(SPACES)?;
    let work_need = c2
        .checked_mul(3)
        .and_then(|x| x.checked_add(size))
        .ok_or(SPACES)?;
    let out_need = rows.checked_mul(rows).ok_or(SPACES)?;
    if a.len() != size {
        return Err(length("a", size, a.len()));
    }
    if gram.len() < c2 {
        return Err(length("gram", c2, gram.len()));
    }
    if work.len() < work_need {
        return Err(length("work", work_need, work.len()));
    }
    if out.len() < out_need {
        return Err(length("out", out_need, out.len()));
    }
    if rows < columns {
        return Err(Error::RankDeficient);
    }
    let at = |r: usize, c: usize| a.get(r * columns + c).map_or(0, |&x| i128::from(x));
    for i in 0..columns {
        for j in 0..columns {
            let mut acc = 0_i128;
            for r in 0..rows {
                acc = acc
                    .checked_add(at(r, i).checked_mul(at(r, j)).ok_or(SPACES)?)
                    .ok_or(SPACES)?;
            }
            *gram.get_mut(i * columns + j).ok_or(SPACES)? =
                i64::try_from(acc).map_err(|_| SPACES)?;
        }
    }
    let (inv_work, rest) = work.split_at_mut(2 * c2);
    let (ginv, t) = rest.split_at_mut(c2);
    match crate::inverse::inverse(gram.get(..c2).ok_or(SPACES)?, columns, inv_work, ginv) {
        Err(Error::Singular) => return Err(Error::RankDeficient),
        other => other?,
    }
    for i in 0..rows {
        for k in 0..columns {
            let mut acc = Fraction::ZERO;
            for s in 0..columns {
                let x = int(a.get(i * columns + s).copied().ok_or(SPACES)?);
                acc = sum(
                    acc,
                    product(x, ginv.get(s * columns + k).copied().ok_or(SPACES)?, false)?,
                )?;
            }
            *t.get_mut(i * columns + k).ok_or(SPACES)? = acc;
        }
    }
    for i in 0..rows {
        for j in 0..rows {
            let mut acc = Fraction::ZERO;
            for k in 0..columns {
                let y = int(a.get(j * columns + k).copied().ok_or(SPACES)?);
                acc = sum(
                    acc,
                    product(t.get(i * columns + k).copied().ok_or(SPACES)?, y, false)?,
                )?;
            }
            *out.get_mut(i * rows + j).ok_or(SPACES)? = acc;
        }
    }
    Ok(())
}
