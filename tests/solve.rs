//! `solve` and `adjugate` against the fixtures, and as properties.

#[cfg(test)]
mod common;

use ricemath_linalg_small::Error;
use ricemath_linalg_small::solve::{adjugate, solve};

#[test]
fn solve_replays_the_fixtures() {
    let rows = common::rows("solve");
    assert!(rows.len() > 20);
    for r in rows {
        let n: usize = r.args[0].parse().unwrap();
        let a: Vec<i64> = common::list(r.args[1]);
        let b: Vec<i64> = common::list(r.args[2]);
        let mut out = vec![7; n];
        let got = solve(&a, n, &b, &mut vec![0; n * (n + 1)], &mut out);
        if r.error == "singular" {
            assert_eq!(got, Err(Error::Singular), "{a:?}");
            assert!(out.iter().all(|&x| x == 7));
        } else {
            let mut want: Vec<i128> = common::list(r.value);
            let den = want.pop().unwrap();
            assert_eq!(got, Ok(den), "{a:?}");
            assert_eq!(out, want, "{a:?}");
        }
    }
}

#[test]
fn adjugate_replays_the_fixtures() {
    let rows = common::rows("adjugate");
    assert!(rows.len() > 40);
    for r in rows {
        let n: usize = r.args[0].parse().unwrap();
        let a: Vec<i64> = common::list(r.args[1]);
        let mut out = vec![0; n * n];
        assert_eq!(adjugate(&a, n, &mut vec![0; n * n], &mut out), Ok(()));
        let want: Vec<i128> = common::list(r.value);
        assert_eq!(out, want, "{a:?}");
    }
}

/// A small deterministic generator of entries from -8 to 8.
#[cfg(test)]
fn next(state: &mut u64) -> i64 {
    *state = state
        .wrapping_mul(6_364_136_223_846_793_005)
        .wrapping_add(1_442_695_040_888_963_407);
    i64::try_from((*state >> 33) % 17).unwrap() - 8
}

#[test]
fn properties_for_sizes_up_to_seven() {
    let mut state = 99_u64;
    for n in 1..=7_usize {
        for _ in 0..60 {
            let a: Vec<i64> = (0..n * n).map(|_| next(&mut state)).collect();
            let b: Vec<i64> = (0..n).map(|_| next(&mut state)).collect();
            let mut adj = vec![0; n * n];
            adjugate(&a, n, &mut vec![0; n * n], &mut adj).unwrap();
            // A times adjugate(A) is d times the identity, with the same d on the diagonal.
            let mut d = None;
            for i in 0..n {
                for j in 0..n {
                    let s: i128 = (0..n)
                        .map(|k| i128::from(a[i * n + k]) * adj[k * n + j])
                        .sum();
                    if i == j {
                        assert_eq!(*d.get_or_insert(s), s);
                    } else {
                        assert_eq!(s, 0);
                    }
                }
            }
            let mut out = vec![0; n];
            match solve(&a, n, &b, &mut vec![0; n * (n + 1)], &mut out) {
                Err(e) => {
                    assert_eq!(e, Error::Singular);
                    assert_eq!(d, Some(0));
                }
                Ok(den) => {
                    assert!(den > 0);
                    for i in 0..n {
                        let s: i128 = (0..n).map(|k| i128::from(a[i * n + k]) * out[k]).sum();
                        assert_eq!(s, i128::from(b[i]) * den);
                    }
                    let mut g = den.unsigned_abs();
                    for &x in &out {
                        let mut y = x.unsigned_abs();
                        while y != 0 {
                            (g, y) = (y, g % y);
                        }
                    }
                    assert_eq!(g, 1, "no common factor");
                }
            }
        }
    }
}

/// True when the result is a length error for the argument `name`.
#[cfg(test)]
fn length<T>(r: &Result<T, Error>, name: &str) -> bool {
    matches!(*r, Err(Error::Length { name: n, .. }) if n == name)
}

#[test]
fn input_rules() {
    let (mut w, mut o) = ([0; 6], [0; 2]);
    assert!(length(&solve(&[1, 2, 3], 2, &[1, 1], &mut w, &mut o), "a"));
    assert!(length(&solve(&[1, 0, 0, 1], 2, &[1], &mut w, &mut o), "b"));
    assert!(length(
        &solve(&[1, 0, 0, 1], 2, &[1, 1], &mut w[..5], &mut o),
        "work"
    ));
    assert!(length(
        &solve(&[1, 0, 0, 1], 2, &[1, 1], &mut w, &mut o[..1]),
        "out"
    ));
    assert_eq!(solve(&[], 0, &[], &mut [], &mut []), Ok(1));
    let mut adj = [0; 4];
    assert!(length(&adjugate(&[1, 2, 3], 2, &mut w, &mut adj), "a"));
    assert!(length(&adjugate(&[1; 4], 2, &mut w[..3], &mut adj), "work"));
    assert!(length(&adjugate(&[1; 4], 2, &mut w, &mut adj[..3]), "out"));
    assert_eq!(adjugate(&[], 0, &mut [], &mut []), Ok(()));
}

#[test]
fn huge_values_give_an_error_and_no_panic() {
    let big = [i64::MAX, i64::MIN, i64::MIN, i64::MAX, 1, 1, 1, 1, 1];
    let _ = solve(&big, 3, &[i64::MIN; 3], &mut [0; 12], &mut [0; 3]);
    let _ = adjugate(&big, 3, &mut [0; 9], &mut [0; 9]);
    let wide = [
        i64::MAX,
        1,
        2,
        3,
        1,
        i64::MAX - 1,
        5,
        7,
        2,
        3,
        i64::MAX - 2,
        11,
        4,
        6,
        8,
        i64::MAX - 3,
    ];
    let r = solve(&wide, 4, &[1; 4], &mut [0; 20], &mut [0; 4]);
    assert!(matches!(r, Err(Error::Overflow { .. })));
}
