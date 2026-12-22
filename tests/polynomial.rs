//! The characteristic polynomial against the fixtures and its laws.

#[cfg(test)]
mod common;

use ricemath_linalg_small::Error;
use ricemath_linalg_small::determinant::determinant;
use ricemath_linalg_small::polynomial::characteristic_polynomial;

#[test]
fn characteristic_polynomial_replays_the_fixtures() {
    let rows = common::rows("characteristic_polynomial");
    assert!(rows.len() > 50);
    for r in rows {
        let n: usize = r.args[0].parse().unwrap();
        let a: Vec<i64> = common::list(r.args[1]);
        let want: Vec<i128> = common::list(r.value);
        let mut out = vec![0; n + 1];
        let got = characteristic_polynomial(&a, n, &mut vec![0; 2 * n * n], &mut out);
        assert_eq!(got, Ok(()), "{a:?}");
        assert_eq!(out, want, "{a:?}");
    }
}

/// The product of two `n` by `n` matrices.
#[cfg(test)]
fn mul(x: &[i128], y: &[i128], n: usize) -> Vec<i128> {
    let mut z = vec![0; n * n];
    for i in 0..n {
        for j in 0..n {
            z[i * n + j] = (0..n).map(|k| x[i * n + k] * y[k * n + j]).sum();
        }
    }
    z
}

#[test]
fn cayley_hamilton_and_determinant_for_other_sizes() {
    // A small linear congruential generator makes the matrices.
    let mut state = 12345_u64;
    let mut next = move || {
        state = state
            .wrapping_mul(6_364_136_223_846_793_005)
            .wrapping_add(1_442_695_040_888_963_407);
        i64::try_from(state >> 60).unwrap() - 8
    };
    for n in 0..=7_usize {
        for _ in 0..8 {
            let a: Vec<i64> = (0..n * n).map(|_| next()).collect();
            let mut c = vec![0; n + 1];
            characteristic_polynomial(&a, n, &mut vec![0; 2 * n * n], &mut c).unwrap();
            assert_eq!(c[0], 1);
            let det = determinant(&a, n, &mut vec![0; n * n]).unwrap();
            let sign = if n % 2 == 0 { 1 } else { -1 };
            assert_eq!(c[n], sign * det, "{a:?}");
            // Horner: p(A) = (...(c0 A + c1 I) A + c2 I ...).
            let wide: Vec<i128> = a.iter().map(|&x| i128::from(x)).collect();
            let mut acc = vec![0; n * n];
            for &coefficient in &c {
                acc = mul(&acc, &wide, n);
                for i in 0..n {
                    acc[i * n + i] += coefficient;
                }
            }
            assert!(acc.iter().all(|&x| x == 0), "{a:?}");
        }
    }
}

#[test]
fn input_rules() {
    let mut out = [7; 1];
    assert_eq!(characteristic_polynomial(&[], 0, &mut [], &mut out), Ok(()));
    assert_eq!(out, [1]);
    let named = |r: Result<(), Error>, want: &str| matches!(r, Err(Error::Length { name, .. }) if name == want);
    assert!(named(
        characteristic_polynomial(&[1, 2, 3], 2, &mut [0; 8], &mut [0; 3]),
        "a"
    ));
    assert!(named(
        characteristic_polynomial(&[1; 4], 2, &mut [0; 7], &mut [0; 3]),
        "work"
    ));
    assert!(named(
        characteristic_polynomial(&[1; 4], 2, &mut [0; 8], &mut [0; 2]),
        "out"
    ));
    assert!(named(
        characteristic_polynomial(&[], 0, &mut [], &mut []),
        "out"
    ));
}

#[test]
fn huge_values_give_an_error_and_no_panic() {
    let big = [i64::MAX, i64::MIN, i64::MIN, i64::MAX, 1, 1, 1, 1, 1];
    let r = characteristic_polynomial(&big, 3, &mut [0; 18], &mut [0; 4]);
    assert!(matches!(r, Err(Error::Overflow { .. })));
    let r = characteristic_polynomial(&[i64::MAX; 100], 10, &mut [0; 200], &mut [0; 11]);
    assert!(matches!(r, Err(Error::Overflow { .. })));
    let r = characteristic_polynomial(&[], usize::MAX, &mut [], &mut []);
    assert!(matches!(r, Err(Error::Overflow { .. })));
}
