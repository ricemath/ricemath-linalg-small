//! Edge inputs: the smallest and the largest numbers, 0, -1 and wrong sizes in each argument of each plain function,
//! and wrong lengths. The result is an error or a value, never a panic. The message names the function.
//! This library has whole numbers only, so no NaN or infinity can be an input or a result.

use core::fmt::Debug;
use core::panic::AssertUnwindSafe;
use ricemath_linalg_small::inverse::{
    identity, inverse, inverse_with_determinant, is_positive_definite_exact, is_symmetric,
    matrix_power, multiply, trace, transpose,
};
use ricemath_linalg_small::spaces::{
    column_space, least_squares_exact, nullspace, nullspace_integer, projection_matrix,
    rank_nullity, residual_exact, row_space, solve_general,
};
use ricemath_linalg_small::{
    Fraction,
    determinant::determinant,
    polynomial::characteristic_polynomial,
    rank, rref,
    solve::{adjugate, solve},
};
use std::panic::catch_unwind;

const SPECIAL: [i64; 9] = [0, -1, 1, 2, 3, 4, i64::MIN, i64::MAX, i64::MAX / 2];
const Z: Fraction = Fraction::ZERO;

/// A size from a number: a negative number is the largest size.
fn size(x: i64) -> usize {
    usize::try_from(x).unwrap_or(usize::MAX)
}

/// Runs the call; a panic gives the name of the function.
fn run<R: Debug, E: Debug>(name: &str, a: &[i64], call: impl FnOnce() -> Result<R, E>) {
    let result = catch_unwind(AssertUnwindSafe(call));
    let result = result.unwrap_or_else(|_| panic!("panic in {name}{a:?}"));
    if let Ok(value) = result {
        let text = format!("{value:?}");
        assert!(!text.contains("NaN"), "{name}{a:?} gave {text}");
    }
}

/// Puts each special value in each argument, alone and in two arguments at the same time.
fn sweep<const N: usize, R: Debug, E: Debug>(
    name: &str,
    good: [i64; N],
    call: impl Fn([i64; N]) -> Result<R, E>,
) {
    let first = call(good);
    assert!(first.is_ok(), "{name}: the good input fails: {first:?}");
    for i in 0..N {
        for j in i..N {
            for x in SPECIAL {
                for y in SPECIAL {
                    let mut a = good;
                    a[j] = y;
                    a[i] = x;
                    run(name, &a, || call(a));
                }
            }
        }
    }
}

macro_rules! sweeps {
    ($($name:ident($($a:ident = $good:expr),+) => $call:expr;)+) => {
        $(sweep(stringify!($name), [$($good),+], |[$($a),+]| $call);)+
    };
}

#[test]
fn determinant_family() {
    sweeps! {
        determinant(a = 3, b = 1, n = 2) => determinant(&[a, b, b, a], size(n), &mut [0; 4]);
        rank(a = 3, b = 1, r = 2, c = 2) => rank(&[a, b, b, a], size(r), size(c), &mut [0; 4]);
        rref(a = 3, b = 1, r = 2, c = 2) => rref(&[a, b, b, a], size(r), size(c), &mut [Z; 4]);
        adjugate(a = 3, b = 1, n = 2) => adjugate(&[a, b, b, a], size(n), &mut [0; 4], &mut [0; 4]);
        characteristic_polynomial(a = 3, b = 1, n = 2) =>
            characteristic_polynomial(&[a, b, b, a], size(n), &mut [0; 8], &mut [0; 3]);
        solve(a = 3, b = 1, n = 2, c = 5) =>
            solve(&[a, b, b, a], size(n), &[c, b], &mut [0; 8], &mut [0; 2]);
    }
}

#[test]
fn inverse_family() {
    sweeps! {
        inverse(a = 3, b = 1, n = 2) => inverse(&[a, b, b, a], size(n), &mut [Z; 8], &mut [Z; 4]);
        inverse_with_determinant(a = 3, b = 1, n = 2) =>
            inverse_with_determinant(&[a, b, b, a], size(n), &mut [Z; 8], &mut [0; 4], &mut [Z; 4]);
        matrix_power(a = 3, b = 1, n = 2, p = 3) =>
            matrix_power(&[a, b, b, a], size(n), p, &mut [Z; 20], &mut [Z; 4]);
        trace(a = 3, b = 1, n = 2) => trace(&[a, b, b, a], size(n));
        transpose(a = 3, b = 1, r = 2, c = 2) => transpose(&[a, b, b, a], size(r), size(c), &mut [0; 4]);
        multiply(a = 3, b = 1, r = 2, k = 2, c = 2) =>
            multiply(&[a, b, b, a], &[b, a, a, b], (size(r), size(k), size(c)), &mut [0; 4]);
        identity(n = 2) => identity(size(n), &mut [0; 4]);
        is_symmetric(a = 3, b = 1, n = 2) => is_symmetric(&[a, b, b, a], size(n));
        is_positive_definite_exact(a = 3, b = 1, n = 2) =>
            is_positive_definite_exact(&[a, b, b, a], size(n), &mut [Z; 8]);
    }
}

#[test]
fn spaces_family() {
    sweeps! {
        nullspace(a = 3, b = 1, r = 2, c = 2) =>
            nullspace(&[a, b, b, a], size(r), size(c), &mut [Z; 8], &mut [Z; 4]);
        nullspace_integer(a = 3, b = 1, r = 2, c = 2) =>
            nullspace_integer(&[a, b, b, a], size(r), size(c), &mut [Z; 8], &mut [0; 4]);
        column_space(a = 3, b = 1, r = 2, c = 2) =>
            column_space(&[a, b, b, a], size(r), size(c), &mut [Z; 8], &mut [0; 4]);
        row_space(a = 3, b = 1, r = 2, c = 2) =>
            row_space(&[a, b, b, a], size(r), size(c), &mut [Z; 8], &mut [Z; 4]);
        rank_nullity(a = 3, b = 1, r = 2, c = 2) =>
            rank_nullity(&[a, b, b, a], size(r), size(c), &mut [0; 4]);
        solve_general(a = 3, b = 1, r = 2, c = 2) =>
            solve_general(&[a, b, b, a], size(r), size(c), &[b, a], &mut [Z; 8], &mut [Z; 2], &mut [Z; 4]);
        least_squares_exact(a = 3, b = 1, r = 2, c = 2) =>
            least_squares_exact(&[a, b, b, a], size(r), size(c), &[b, a], &mut [0; 6], &mut [0; 8], &mut [Z; 2]);
        residual_exact(a = 3, b = 1, r = 2, c = 2) =>
            residual_exact(&[a, b, b, a], size(r), size(c), &[b, a], &[Z, Z], &mut [Z; 2]);
        projection_matrix(a = 3, b = 1, r = 2, c = 2) =>
            projection_matrix(&[a, b, b, a], size(r), size(c), &mut [0; 4], &mut [Z; 16], &mut [Z; 4]);
    }
}

#[test]
fn empty_lists_and_wrong_lengths_give_errors() {
    let l = |name: &str, a: &[i64]| run(name, a, || determinant(a, 2, &mut [0; 4]));
    for len in 0..6 {
        l("determinant", &[1, 2, 3, 4, 5][..len.min(5)]);
    }
    assert!(determinant(&[1, 2, 3], 2, &mut [0; 4]).is_err());
    assert!(determinant(&[1, 2, 3, 4], 2, &mut []).is_err());
    assert!(rank(&[], 2, 2, &mut []).is_err());
    assert!(rref(&[], 2, 2, &mut []).is_err());
    assert!(inverse(&[], 2, &mut [], &mut []).is_err());
    assert!(solve(&[1, 0, 0, 1], 2, &[1], &mut [0; 8], &mut [0; 2]).is_err());
    assert!(transpose(&[1], 2, 2, &mut [0; 4]).is_err());
    assert!(multiply(&[1], &[1], (2, 2, 2), &mut [0; 4]).is_err());
    assert!(identity(2, &mut []).is_err());
    assert!(trace(&[], 2).is_err());
    assert!(is_symmetric(&[], 2).is_err());
    assert!(nullspace(&[], 2, 2, &mut [], &mut []).is_err());
    assert!(
        solve_general(
            &[1, 0, 0, 1],
            2,
            2,
            &[1],
            &mut [Z; 8],
            &mut [Z; 2],
            &mut [Z; 4]
        )
        .is_err()
    );
}
