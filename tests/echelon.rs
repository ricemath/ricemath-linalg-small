//! Exact rank and reduced row echelon form against fixtures and properties.

#[cfg(test)]
mod common;

use ricemath_linalg_small::Error;
use ricemath_linalg_small::echelon::{Fraction, rank, rref};

/// The integer or rational text in one fixture item.
#[cfg(test)]
fn ratio(text: &str) -> Fraction {
    let (n, d) = text.split_once('/').unwrap_or((text, "1"));
    Fraction::new(n.parse().unwrap(), d.parse().unwrap()).unwrap()
}

#[test]
fn rank_replays_the_fixtures() {
    let fixtures = common::rows("rank");
    assert!(fixtures.len() > 90);
    for row in fixtures {
        let rows = row.args[0].parse().unwrap();
        let columns = row.args[1].parse().unwrap();
        let a: Vec<i64> = common::list(row.args[2]);
        assert_eq!(row.error, "");
        assert_eq!(
            rank(&a, rows, columns, &mut vec![0; a.len()]),
            Ok(row.value.parse().unwrap()),
            "{a:?}"
        );
    }
}

#[test]
fn rref_replays_the_fixtures() {
    let fixtures = common::rows("rref");
    assert!(fixtures.len() > 90);
    for row in fixtures {
        let rows = row.args[0].parse().unwrap();
        let columns = row.args[1].parse().unwrap();
        let a: Vec<i64> = common::list(row.args[2]);
        let mut out = vec![ratio("0"); a.len()];
        assert_eq!(row.error, "");
        let expected: Vec<Fraction> = row.value.split(',').map(ratio).collect();
        assert_eq!(
            rref(&a, rows, columns, &mut out),
            rank(&a, rows, columns, &mut vec![0; a.len()])
        );
        assert_eq!(out, expected, "{a:?}");
    }
}

/// The greatest common divisor of two positive integers.
#[cfg(test)]
fn gcd(mut a: i128, mut b: i128) -> i128 {
    while b != 0 {
        (a, b) = (b, a % b);
    }
    a
}

/// Check pivot order, pivot columns, zero rows and canonical fractions.
#[cfg(test)]
fn check_form(out: &[Fraction], columns: usize, expected_rank: usize) {
    let mut previous = None;
    let mut zero_seen = false;
    let mut found = 0;
    for row in out.chunks_exact(columns) {
        for x in row {
            assert!(x.denom() > 0);
            assert_eq!(gcd(x.numer().abs(), x.denom()), 1);
        }
        if let Some(c) = row.iter().position(|x| x.numer() != 0) {
            assert!(!zero_seen);
            assert!(previous.is_none_or(|p| p < c));
            assert_eq!(row[c], ratio("1"));
            for other in out.chunks_exact(columns) {
                if other != row {
                    assert_eq!(other[c], ratio("0"));
                }
            }
            previous = Some(c);
            found += 1;
        } else {
            zero_seen = true;
        }
    }
    assert_eq!(found, expected_rank);
}

#[test]
fn rectangular_properties_and_idempotence() {
    let mut state = 17_u64;
    for rows in 1..=8 {
        for columns in 1..=9 {
            for sample in 0..12 {
                let mut a: Vec<i64> = (0..rows * columns)
                    .map(|_| {
                        state = state
                            .wrapping_mul(6_364_136_223_846_793_005)
                            .wrapping_add(1);
                        i64::try_from((state >> 32) % 7).unwrap() - 3
                    })
                    .collect();
                if sample % 3 == 0 {
                    a[..columns].fill(0);
                }
                if sample % 3 == 1 && rows > 1 {
                    for c in 0..columns {
                        a[(rows - 1) * columns + c] = a[c];
                    }
                }
                let mut out = vec![ratio("0"); a.len()];
                let r = rref(&a, rows, columns, &mut out).unwrap();
                assert_eq!(rank(&a, rows, columns, &mut vec![0; a.len()]), Ok(r));
                check_form(&out, columns, r);
                // Scale each rational row to integers: this preserves its row space.
                let integers: Vec<i64> = out
                    .chunks_exact(columns)
                    .flat_map(|row| {
                        let d = row.iter().fold(1, |d, x| d / gcd(d, x.denom()) * x.denom());
                        row.iter()
                            .map(move |x| i64::try_from(x.numer() * (d / x.denom())).unwrap())
                    })
                    .collect();
                let mut twice = vec![ratio("0"); a.len()];
                assert_eq!(rref(&integers, rows, columns, &mut twice), Ok(r));
                assert_eq!(twice, out);
                a.reverse();
                assert_eq!(rank(&a, rows, columns, &mut vec![0; a.len()]), Ok(r));
            }
        }
    }
}

#[test]
fn input_rules_and_empty_shapes() {
    let mut work = [0; 6];
    let mut out = [ratio("7"); 7];
    assert_eq!(
        rank(&[1; 5], 2, 3, &mut work),
        Err(Error::Length {
            name: "a",
            expected: 6,
            found: 5
        })
    );
    assert_eq!(
        rank(&[1; 6], 2, 3, &mut work[..5]),
        Err(Error::Length {
            name: "work",
            expected: 6,
            found: 5
        })
    );
    assert_eq!(
        rref(&[1; 7], 2, 3, &mut out),
        Err(Error::Length {
            name: "a",
            expected: 6,
            found: 7
        })
    );
    assert_eq!(
        rref(&[1; 6], 2, 3, &mut out[..5]),
        Err(Error::Length {
            name: "out",
            expected: 6,
            found: 5
        })
    );
    assert_eq!(out, [ratio("7"); 7]);
    for (rows, columns) in [(0, 0), (0, 3), (4, 0), (usize::MAX, 0), (0, usize::MAX)] {
        assert_eq!(rank(&[], rows, columns, &mut []), Ok(0));
        assert_eq!(rref(&[], rows, columns, &mut []), Ok(0));
    }
    assert!(matches!(
        rank(&[], usize::MAX, 2, &mut []),
        Err(Error::Overflow { function: "rank" })
    ));
    assert!(matches!(
        rref(&[], usize::MAX, 2, &mut []),
        Err(Error::Overflow { function: "rref" })
    ));
    assert_eq!(rref(&[2; 6], 2, 3, &mut out), Ok(1));
    assert_eq!(out[6], ratio("7"));
}

#[test]
fn extreme_values_return_errors_without_panics() {
    let mut out = [ratio("0"); 16];
    for n in 1..=4 {
        let a: Vec<i64> = (0..n * n)
            .map(|i| if i % 3 == 0 { i64::MIN } else { i64::MAX })
            .collect();
        let _ = rank(&a, n, n, &mut [0; 16]);
        let _ = rref(&a, n, n, &mut out);
    }
    let a = [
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
    assert_eq!(
        rank(&a, 4, 4, &mut [0; 16]),
        Err(Error::Overflow { function: "rank" })
    );
    assert_eq!(
        rref(&a, 4, 4, &mut out),
        Err(Error::Overflow { function: "rref" })
    );
    assert_eq!(rref(&[i64::MIN, i64::MAX], 1, 2, &mut out), Ok(1));
    assert_eq!(
        out[1],
        Fraction::new(-i128::from(i64::MAX), -i128::from(i64::MIN)).unwrap()
    );
}

#[test]
fn unrepresentable_rectangular_rref_returns_overflow() {
    // The last entry in the first row of the RREF is -m^3.
    let m = i64::MAX;
    let a = [1, m, 0, 0, 0, 1, m, 0, 0, 0, 1, m];
    let mut out = [Fraction::ZERO; 12];
    assert_eq!(
        rref(&a, 3, 4, &mut out),
        Err(Error::Overflow { function: "rref" })
    );
}
