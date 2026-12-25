//! Exact inverse, null space, spaces, general solution, least squares and definiteness.

use ricemath_linalg_small::inverse::{
    identity, inverse, inverse_with_determinant, is_positive_definite_exact, is_symmetric,
    matrix_power, multiply, trace, transpose,
};
use ricemath_linalg_small::spaces::{
    GeneralSolution, column_space, least_squares_exact, nullspace, nullspace_integer,
    projection_matrix, rank_nullity, residual_exact, row_space, solve_general,
};
use ricemath_linalg_small::{Error, Ratio};

const Z: Ratio = Ratio {
    numerator: 0,
    denominator: 1,
};

fn r(n: i128, d: i128) -> Ratio {
    Ratio {
        numerator: n,
        denominator: d,
    }
}

fn gcd(a: i128, b: i128) -> i128 {
    if b == 0 { a.abs() } else { gcd(b, a % b) }
}

/// Exact `x * y + acc` of reduced fractions, small values only.
fn fma(x: Ratio, y: Ratio, acc: Ratio) -> Ratio {
    let n =
        x.numerator * y.numerator * acc.denominator + acc.numerator * x.denominator * y.denominator;
    let d = x.denominator * y.denominator * acc.denominator;
    let g = gcd(n, d).max(1);
    r(n / g, d / g)
}

fn frac(text: &str) -> Ratio {
    let (n, d) = text.split_once('/').unwrap_or((text, "1"));
    r(n.parse().unwrap(), d.parse().unwrap())
}

fn ints(text: &str) -> Vec<i64> {
    text.split(',')
        .filter(|t| !t.is_empty())
        .map(|t| t.parse().unwrap())
        .collect()
}

/// The rows (args, error, value) of one function of `spaces.tsv`.
fn fixture(function: &str) -> Vec<(Vec<&'static str>, &'static str, &'static str)> {
    let text = include_str!("fixtures/spaces.tsv");
    let rows: Vec<_> = text
        .lines()
        .skip(2)
        .map(|l| l.split('\t').collect::<Vec<_>>())
        .filter(|c| c[0] == function)
        .map(|c| (c[1].split(';').collect(), c[2], c[3]))
        .collect();
    assert!(!rows.is_empty());
    rows
}

#[test]
fn inverse_hand_values() {
    let (mut w, mut o) = ([Z; 8], [Z; 4]);
    assert_eq!(inverse(&[2, 1, 5, 3], 2, &mut w, &mut o), Ok(()));
    assert_eq!(o, [r(3, 1), r(-1, 1), r(-5, 1), r(2, 1)]);
    assert_eq!(inverse(&[1, 2, 3, 4], 2, &mut w, &mut o), Ok(()));
    assert_eq!(o, [r(-2, 1), r(1, 1), r(3, 2), r(-1, 2)]);
    let mut dw = [0; 4];
    assert_eq!(
        inverse_with_determinant(&[2, 1, 5, 3], 2, &mut w, &mut dw, &mut o),
        Ok(1)
    );
    assert_eq!(
        inverse(&[1, 2, 2, 4], 2, &mut w, &mut o),
        Err(Error::Singular)
    );
}

#[test]
fn inverse_input_rules() {
    let (mut w, mut o) = ([Z; 8], [Z; 4]);
    assert!(matches!(
        inverse(&[], 0, &mut w, &mut o),
        Err(Error::InvalidInput { .. })
    ));
    assert!(matches!(
        inverse(&[1, 2, 3], 2, &mut w, &mut o),
        Err(Error::Length { name: "a", .. })
    ));
    assert!(matches!(
        inverse(&[1, 0, 0, 1], 2, &mut w[..7], &mut o),
        Err(Error::Length { name: "work", .. })
    ));
    assert!(matches!(
        inverse(&[1, 0, 0, 1], 2, &mut w, &mut o[..3]),
        Err(Error::Length { name: "out", .. })
    ));
}

#[test]
fn inverse_replays_the_fixtures_and_multiplies_to_identity() {
    let mut hilbert_ok = 0;
    for (args, error, value) in fixture("inverse") {
        let n: usize = args[0].parse().unwrap();
        let a = ints(args[1]);
        let (mut w, mut o) = (vec![Z; 2 * n * n], vec![Z; n * n]);
        match inverse(&a, n, &mut w, &mut o) {
            Ok(()) => {
                assert_eq!(error, "");
                let want: Vec<Ratio> = value.split(',').map(frac).collect();
                assert_eq!(o, want, "{a:?}");
                for i in 0..n {
                    for j in 0..n {
                        let mut acc = Z;
                        for k in 0..n {
                            acc = fma(r(i128::from(a[i * n + k]), 1), o[k * n + j], acc);
                        }
                        assert_eq!(acc, r(i128::from(i == j), 1));
                    }
                }
                if a[0] > 1000 {
                    hilbert_ok = hilbert_ok.max(n);
                }
            }
            Err(Error::Singular) => assert_eq!(error, "Singular"),
            Err(e) => panic!("{e}"),
        }
    }
    // The largest scaled Hilbert matrix that the exact type holds.
    assert_eq!(hilbert_ok, 8);
}

#[test]
fn nullspace_hand_values_and_integer_form() {
    let a = [1, 2, 3, 2, 4, 6];
    let (mut w, mut o) = ([Z; 6], [Z; 6]);
    assert_eq!(nullspace(&a, 2, 3, &mut w, &mut o), Ok(2));
    assert_eq!(o, [r(-2, 1), r(1, 1), Z, r(-3, 1), Z, r(1, 1)]);
    let mut i = [0_i128; 6];
    assert_eq!(nullspace_integer(&a, 2, 3, &mut w, &mut i), Ok(2));
    assert_eq!(i, [-2, 1, 0, -3, 0, 1]);
    assert_eq!(
        nullspace_integer(&[2, 3, 4, 6, 1, 1], 3, 2, &mut w, &mut i),
        Ok(0)
    );
    // A fraction: x/2 + y/3 = 0 as the row 3, 2.
    assert_eq!(nullspace_integer(&[3, 2], 1, 2, &mut w, &mut i), Ok(1));
    assert_eq!(i[..2], [-2, 3]);
    assert_eq!(rank_nullity(&a, 2, 3, &mut [0; 6]), Ok((1, 2)));
}

#[test]
fn nullspace_input_rules() {
    let (mut w, mut o) = ([Z; 6], [Z; 6]);
    assert!(matches!(
        nullspace(&[], 0, 3, &mut w, &mut o),
        Err(Error::InvalidInput { .. })
    ));
    assert!(matches!(
        nullspace(&[1, 2], 1, 3, &mut w, &mut o),
        Err(Error::Length { name: "a", .. })
    ));
    assert!(matches!(
        nullspace(&[1, 2, 3], 1, 3, &mut w, &mut o[..3]),
        Err(Error::Length { name: "out", .. })
    ));
    assert!(matches!(
        column_space(&[1, 2, 3], 1, 3, &mut w[..2], &mut [0; 3]),
        Err(Error::Length { name: "work", .. })
    ));
}

#[test]
fn nullspace_fixtures_rank_and_orthogonality() {
    let rn = fixture("rank_nullity");
    let ns = fixture("nullspace_integer");
    assert_eq!(rn.len(), ns.len());
    assert!(rn.len() >= 40);
    for ((args, _, rank_value), (_, _, vectors)) in rn.iter().zip(&ns) {
        let (rows, cols): (usize, usize) = (args[0].parse().unwrap(), args[1].parse().unwrap());
        let a = ints(args[2]);
        let (rk, nl) = rank_nullity(&a, rows, cols, &mut vec![0; rows * cols]).unwrap();
        assert_eq!(format!("{rk},{nl}"), *rank_value);
        let mut w = vec![Z; rows * cols];
        let mut o = vec![0_i128; cols * cols];
        let count = nullspace_integer(&a, rows, cols, &mut w, &mut o).unwrap();
        assert_eq!(count, cols - rk);
        let want: Vec<i128> = vectors
            .split('|')
            .flat_map(|v| v.split(','))
            .filter(|t| !t.is_empty())
            .map(|t| t.parse().unwrap())
            .collect();
        assert_eq!(o[..count * cols], want[..], "{a:?}");
        let mut rat = vec![Z; cols * cols];
        assert_eq!(nullspace(&a, rows, cols, &mut w, &mut rat), Ok(count));
        let mut basis = vec![0_i64; rows * cols];
        assert_eq!(column_space(&a, rows, cols, &mut w, &mut basis), Ok(rk));
        let mut rs = vec![Z; rows * cols];
        assert_eq!(row_space(&a, rows, cols, &mut w, &mut rs), Ok(rk));
        for v in 0..count {
            for i in 0..rows {
                let mut acc = Z;
                let mut acc_rat = Z;
                for j in 0..cols {
                    acc = fma(
                        r(i128::from(a[i * cols + j]), 1),
                        r(o[v * cols + j], 1),
                        acc,
                    );
                    acc_rat = fma(
                        r(i128::from(a[i * cols + j]), 1),
                        rat[v * cols + j],
                        acc_rat,
                    );
                }
                assert_eq!((acc, acc_rat), (Z, Z));
            }
        }
    }
}

#[test]
fn column_and_row_space_hand_values() {
    let (mut w, mut c, mut s) = ([Z; 6], [0; 6], [Z; 6]);
    assert_eq!(
        column_space(&[0, 1, 2, 0, 2, 4], 2, 3, &mut w, &mut c),
        Ok(1)
    );
    assert_eq!(c[..2], [1, 2]);
    assert_eq!(row_space(&[0, 1, 2, 0, 2, 4], 2, 3, &mut w, &mut s), Ok(1));
    assert_eq!(s[..3], [Z, r(1, 1), r(2, 1)]);
}

#[test]
fn solve_general_hand_values() {
    let a = [1, 2, 3, 2, 4, 6];
    let (mut w, mut p, mut b) = ([Z; 8], [Z; 3], [Z; 6]);
    assert_eq!(
        solve_general(&a, 2, 3, &[6, 12], &mut w, &mut p, &mut b),
        Ok(GeneralSolution::Solution { nullity: 2 })
    );
    assert_eq!(p, [r(6, 1), Z, Z]);
    assert_eq!(b, [r(-2, 1), r(1, 1), Z, r(-3, 1), Z, r(1, 1)]);
    assert_eq!(
        solve_general(&a, 2, 3, &[6, 13], &mut w, &mut p, &mut b),
        Ok(GeneralSolution::Inconsistent)
    );
    assert!(matches!(
        solve_general(&a, 2, 3, &[6], &mut w, &mut p, &mut b),
        Err(Error::Length { name: "b", .. })
    ));
    assert!(matches!(
        solve_general(&[], 0, 3, &[], &mut w, &mut p, &mut b),
        Err(Error::InvalidInput { .. })
    ));
}

#[test]
fn least_squares_hand_values_and_residual() {
    let a = [1, 0, 1, 1, 1, 2];
    let (mut g, mut w, mut x) = ([0; 6], [0; 8], [Z; 2]);
    assert_eq!(
        least_squares_exact(&a, 3, 2, &[1, 2, 4], &mut g, &mut w, &mut x),
        Ok(())
    );
    assert_eq!(x, [r(5, 6), r(3, 2)]);
    let mut res = [Z; 3];
    assert_eq!(
        residual_exact(&a, 3, 2, &[1, 2, 4], &x, &mut res),
        Ok(r(1, 6))
    );
    assert_eq!(res, [r(1, 6), r(-1, 3), r(1, 6)]);
    assert_eq!(
        least_squares_exact(
            &[1, 2, 2, 4, 3, 6],
            3,
            2,
            &[1, 2, 3],
            &mut g,
            &mut w,
            &mut x
        ),
        Err(Error::RankDeficient)
    );
    assert_eq!(
        least_squares_exact(&[1, 2], 1, 2, &[1], &mut g, &mut w, &mut x),
        Err(Error::RankDeficient)
    );
    assert!(matches!(
        least_squares_exact(&a, 3, 2, &[1, 2], &mut g, &mut w, &mut x),
        Err(Error::Length { name: "b", .. })
    ));
    assert!(matches!(
        least_squares_exact(&[], 0, 2, &[], &mut g, &mut w, &mut x),
        Err(Error::InvalidInput { .. })
    ));
}

#[test]
fn least_squares_fixtures() {
    for (args, error, value) in fixture("least_squares") {
        let (rows, cols): (usize, usize) = (args[0].parse().unwrap(), args[1].parse().unwrap());
        let (a, b) = (ints(args[2]), ints(args[3]));
        let (mut g, mut w, mut x) = (
            vec![0; cols * cols + cols],
            vec![0; cols * (cols + 2)],
            vec![Z; cols],
        );
        let got = least_squares_exact(&a, rows, cols, &b, &mut g, &mut w, &mut x);
        if error == "RankDeficient" {
            assert_eq!(got, Err(Error::RankDeficient));
            continue;
        }
        assert_eq!(got, Ok(()));
        let parts: Vec<&str> = value.split('|').collect();
        let want_x: Vec<Ratio> = parts[0].split(',').map(frac).collect();
        assert_eq!(x, want_x);
        let mut res = vec![Z; rows];
        let norm = residual_exact(&a, rows, cols, &b, &x, &mut res).unwrap();
        assert_eq!(norm, frac(parts[2]));
        let want_r: Vec<Ratio> = parts[1].split(',').map(frac).collect();
        assert_eq!(res, want_r);
        for j in 0..cols {
            let mut acc = Z;
            for i in 0..rows {
                acc = fma(r(i128::from(a[i * cols + j]), 1), res[i], acc);
            }
            assert_eq!(acc, Z, "A' * residual");
        }
    }
}

#[test]
fn projection_matrix_is_idempotent() {
    let a = [1, 0, 1, 1, 1, 2];
    let (mut g, mut w, mut p) = ([0; 4], [Z; 12 + 6], [Z; 9]);
    assert_eq!(projection_matrix(&a, 3, 2, &mut g, &mut w, &mut p), Ok(()));
    assert_eq!(p[0], r(5, 6));
    for i in 0..3 {
        for j in 0..3 {
            let mut acc = Z;
            for k in 0..3 {
                acc = fma(p[i * 3 + k], p[k * 3 + j], acc);
            }
            assert_eq!(acc, p[i * 3 + j]);
        }
    }
    assert_eq!(
        projection_matrix(&[1, 2, 2, 4], 2, 2, &mut g, &mut w, &mut p),
        Err(Error::RankDeficient)
    );
}

#[test]
fn matrix_power_values() {
    let (mut w, mut o) = ([Z; 20], [Z; 4]);
    assert_eq!(matrix_power(&[1, 1, 1, 0], 2, 10, &mut w, &mut o), Ok(()));
    assert_eq!(o, [r(89, 1), r(55, 1), r(55, 1), r(34, 1)]);
    assert_eq!(matrix_power(&[1, 1, 1, 0], 2, 0, &mut w, &mut o), Ok(()));
    assert_eq!(o, [r(1, 1), Z, Z, r(1, 1)]);
    assert_eq!(matrix_power(&[1, 2, 3, 4], 2, -1, &mut w, &mut o), Ok(()));
    assert_eq!(o, [r(-2, 1), r(1, 1), r(3, 2), r(-1, 2)]);
    assert_eq!(
        matrix_power(&[1, 2, 2, 4], 2, -1, &mut w, &mut o),
        Err(Error::Singular)
    );
    assert!(matches!(
        matrix_power(&[2, 0, 0, 2], 2, 200, &mut w, &mut o),
        Err(Error::Overflow { .. })
    ));
    assert!(matches!(
        matrix_power(&[1, 2, 3], 2, 2, &mut w, &mut o),
        Err(Error::Length { .. })
    ));
}

#[test]
fn small_helpers() {
    let mut t = [0; 6];
    assert_eq!(transpose(&[1, 2, 3, 4, 5, 6], 2, 3, &mut t), Ok(()));
    assert_eq!(t, [1, 4, 2, 5, 3, 6]);
    let mut m = [0_i128; 4];
    assert_eq!(
        multiply(&[1, 2, 3, 4], &[5, 6, 7, 8], (2, 2, 2), &mut m),
        Ok(())
    );
    assert_eq!(m, [19, 22, 43, 50]);
    assert_eq!(trace(&[1, 2, 3, 4], 2), Ok(5));
    assert!(trace(&[1, 2, 3], 2).is_err());
    let mut i = [7; 4];
    assert_eq!(identity(2, &mut i), Ok(()));
    assert_eq!(i, [1, 0, 0, 1]);
    assert_eq!(is_symmetric(&[1, 2, 2, 1], 2), Ok(true));
    assert_eq!(is_symmetric(&[1, 2, 3, 1], 2), Ok(false));
}

#[test]
fn positive_definite_hand_values_and_fixtures() {
    let mut w = [Z; 4];
    assert_eq!(
        is_positive_definite_exact(&[2, -1, -1, 2], 2, &mut w),
        Ok(true)
    );
    assert_eq!(
        is_positive_definite_exact(&[1, 2, 2, 1], 2, &mut w),
        Ok(false)
    );
    assert_eq!(
        is_positive_definite_exact(&[1, 2, 3, 4], 2, &mut w),
        Ok(false)
    );
    assert!(matches!(
        is_positive_definite_exact(&[], 0, &mut w),
        Err(Error::InvalidInput { .. })
    ));
    assert!(matches!(
        is_positive_definite_exact(&[1, 0, 0, 1], 2, &mut w[..3]),
        Err(Error::Length { .. })
    ));
    for (args, _, value) in fixture("positive_definite") {
        let n: usize = args[0].parse().unwrap();
        let mut work = vec![Z; n * n];
        assert_eq!(
            is_positive_definite_exact(&ints(args[1]), n, &mut work),
            Ok(value == "true"),
            "{args:?}"
        );
    }
}
