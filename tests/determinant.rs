//! The seed functions against the fixtures.

#[cfg(test)]
mod common;

use ricemath_linalg_small::Error;
use ricemath_linalg_small::determinant::determinant;

#[test]
fn determinant_replays_the_fixtures() {
    let rows = common::rows("determinant");
    assert!(rows.len() > 70);
    for r in rows {
        let n: usize = r.args[0].parse().unwrap();
        let a: Vec<i64> = common::list(r.args[1]);
        let got = determinant(&a, n, &mut vec![0; n * n]);
        if r.error == "overflow" {
            assert!(matches!(got, Err(Error::Overflow { .. })));
        } else {
            assert_eq!(got, Ok(r.value.parse().unwrap()), "{a:?}");
        }
    }
}

#[test]
fn input_rules() {
    assert_eq!(determinant(&[], 0, &mut []), Ok(1));
    let length = |r| matches!(r, Err(Error::Length { .. }));
    assert!(length(determinant(&[1, 2, 3], 2, &mut [0; 4])));
    assert!(length(determinant(&[1, 2, 3, 4], 2, &mut [0; 3])));
}
