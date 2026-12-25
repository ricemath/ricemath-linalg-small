//! Fixture replay of the inverse and rank functions through the C boundary, and one invalid input.
use core::ptr;
use ricemath_linalg_small_capi::{spaces_api::*, *};

#[cfg(test)]
fn rows(function: &str) -> Vec<Vec<&'static str>> {
    include_str!("../../tests/fixtures/spaces.tsv")
        .lines()
        .skip(2)
        .map(|line| line.split('\t').collect::<Vec<_>>())
        .filter(|c| c[0] == function)
        .collect()
}
#[cfg(test)]
fn matrix(a: &[i64], rows: usize, columns: usize) -> Matrix {
    Matrix {
        data: a.as_ptr(),
        len: a.len(),
        rows,
        columns,
    }
}
#[cfg(test)]
fn empty_input() -> Input {
    Input {
        data: ptr::null(),
        len: 0,
    }
}
#[cfg(test)]
fn no_rationals() -> Rationals {
    Rationals {
        data: ptr::null_mut(),
        len: 0,
    }
}
#[cfg(test)]
fn zero() -> Rational {
    Rational {
        numerator: Integer::from(0),
        denominator: Integer::from(1),
    }
}

#[test]
fn inverse_replays_fixtures() {
    for c in rows("inverse") {
        let args: Vec<&str> = c[1].split(';').collect();
        let n: usize = args[0].parse().unwrap();
        let a: Vec<i64> = args[1].split(',').map(|t| t.parse().unwrap()).collect();
        let mut out = vec![zero(); n * n];
        let mut counts = [0_usize; 2];
        let result = Rationals {
            data: out.as_mut_ptr(),
            len: out.len(),
        };
        // SAFETY: All buffers are live, correctly sized and disjoint.
        let status = unsafe {
            rm_python_inverse(
                matrix(&a, n, n),
                empty_input(),
                no_rationals(),
                0,
                result,
                counts.as_mut_ptr(),
                ptr::null_mut(),
            )
        };
        if c[2].is_empty() {
            assert_eq!(status, 0, "{}", c[1]);
            for (got, text) in out.iter().zip(c[3].split(',')) {
                let (num, den) = text.split_once('/').unwrap_or((text, "1"));
                assert_eq!(got.numerator, Integer::from(num.parse::<i128>().unwrap()));
                assert_eq!(got.denominator, Integer::from(den.parse::<i128>().unwrap()));
            }
        } else {
            assert_ne!(status, 0, "{}", c[1]);
        }
    }
}

#[test]
fn rank_nullity_replays_fixtures() {
    for c in rows("rank_nullity") {
        let args: Vec<&str> = c[1].split(';').collect();
        let (r, n): (usize, usize) = (args[0].parse().unwrap(), args[1].parse().unwrap());
        let a: Vec<i64> = args[2].split(',').map(|t| t.parse().unwrap()).collect();
        let mut out = vec![zero(); 2];
        let mut counts = [0_usize; 2];
        let result = Rationals {
            data: out.as_mut_ptr(),
            len: out.len(),
        };
        // SAFETY: All buffers are live, correctly sized and disjoint.
        let status = unsafe {
            rm_python_rank_nullity(
                matrix(&a, r, n),
                empty_input(),
                no_rationals(),
                0,
                result,
                counts.as_mut_ptr(),
                ptr::null_mut(),
            )
        };
        assert_eq!(status, 0, "{}", c[1]);
        let (rank, nullity) = c[3].split_once(',').unwrap();
        assert_eq!(counts[0], rank.parse::<usize>().unwrap());
        assert_eq!(
            out[0].numerator,
            Integer::from(nullity.parse::<i128>().unwrap())
        );
    }
}

#[test]
fn inverse_of_a_non_square_matrix_fails_and_keeps_the_output() {
    let a = [1_i64, 2, 3, 4, 5, 6];
    let mut out = vec![zero(); 6];
    let mut counts = [7_usize; 2];
    let result = Rationals {
        data: out.as_mut_ptr(),
        len: out.len(),
    };
    // SAFETY: All buffers are live, correctly sized and disjoint.
    let status = unsafe {
        rm_python_inverse(
            matrix(&a, 2, 3),
            empty_input(),
            no_rationals(),
            0,
            result,
            counts.as_mut_ptr(),
            ptr::null_mut(),
        )
    };
    assert_eq!(status, 1);
    assert_eq!(counts, [7, 7]);
    assert_eq!(out[0].numerator, Integer::from(0));
}
