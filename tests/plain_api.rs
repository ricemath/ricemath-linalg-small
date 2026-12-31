//! The plain calls and their results do not change: `tests/data/plain_api.tsv` has each call and its result.
//! `{:?}` of a value is its exact text. The gate runs this test on each processor that it tests on, so the file
//! also proves the same result on all of them. After a wanted change run it with `WRITE_PINS=1`.

use core::fmt::Debug;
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
use std::collections::BTreeMap;

const Z: Fraction = Fraction::ZERO;

/// The call as text, and its result. A buffer that the call fills is a part of the result.
macro_rules! pins {
    ($($call:expr;)+) => { [$((stringify!($call), text(&$call))),+] };
}

fn text(value: &impl Debug) -> String {
    format!("{value:?}")
}

/// Runs a call that fills `out`, and returns both.
fn with<T: Clone, R>(out: &[T], call: impl FnOnce(&mut [T]) -> R) -> (R, Vec<T>) {
    let mut out = out.to_vec();
    (call(&mut out), out)
}

fn table(text: &str) -> BTreeMap<String, String> {
    text.lines()
        .filter_map(|line| line.split_once('\t'))
        .map(|(call, result)| (call.to_string(), result.to_string()))
        .collect()
}

/// The calls of `old` that are absent or have another result in `new`. A new call is not a change.
fn changes(old: &str, new: &str) -> Vec<String> {
    let new = table(new);
    table(old)
        .into_iter()
        .filter(|(call, result)| new.get(call) != Some(result))
        .map(|(call, result)| format!("{call}: was {result}, is {:?}", new.get(&call)))
        .collect()
}

fn first_calls() -> Vec<(&'static str, String)> {
    pins! {
        determinant(&[2, -3, 7, 5, 11, -13, 17, 19, 23], 3, &mut [0; 9]);
        determinant(&[i64::MAX, 1, 1, i64::MAX], 2, &mut [0; 4]);
        determinant(&[], 0, &mut []);
        determinant(&[1, 2, 3], 2, &mut [0; 4]);
        rank(&[2, 4, 6, 1, 2, 3, 7, 1, 5], 3, 3, &mut [0; 9]);
        rank(&[3, -7, 11, 13, 17, -19], 2, 3, &mut [0; 6]);
        with(&[Z; 6], |out| rref(&[3, -7, 11, 13, 17, -19], 2, 3, out));
        with(&[Z; 9], |out| rref(&[2, 4, 6, 1, 2, 3, 7, 1, 5], 3, 3, out));
        with(&[Z; 16], |out| inverse(&[3, 5, 7, 11], 2, &mut [Z; 16], out));
        with(&[Z; 16], |out| inverse(&[2, -3, 7, 5, 11, -13, 17, 19, 23], 3, &mut [Z; 32], out));
        with(&[Z; 16], |out| inverse(&[1, 2, 2, 4], 2, &mut [Z; 16], out));
        with(&[Z; 16], |out| inverse_with_determinant(&[3, 5, 7, 11], 2, &mut [Z; 16], &mut [0; 8], out));
        with(&[Z; 16], |out| matrix_power(&[3, 5, 7, 11], 2, 5, &mut [Z; 32], out));
        with(&[Z; 16], |out| matrix_power(&[3, 5, 7, 11], 2, -3, &mut [Z; 32], out));
        with(&[Z; 16], |out| matrix_power(&[3, 5, 7, 11], 2, 0, &mut [Z; 32], out));
        trace(&[3, 5, 7, 11], 2);
        trace(&[i64::MAX, 1, 1, i64::MAX], 2);
        with(&[0; 6], |out| transpose(&[3, -7, 11, 13, 17, -19], 2, 3, out));
        with(&[0; 8], |out| multiply(&[3, -7, 11, 13, 17, -19], &[2, 5, -4, 9, 1, 8], (2, 3, 2), out));
        with(&[0; 9], |out| identity(3, out));
        is_symmetric(&[3, 5, 5, 11], 2);
        is_symmetric(&[3, 5, 7, 11], 2);
        is_positive_definite_exact(&[4, 1, 1, 3], 2, &mut [Z; 16]);
        is_positive_definite_exact(&[1, 2, 2, 1], 2, &mut [Z; 16]);
        with(&[0; 4], |out| characteristic_polynomial(&[3, 5, 7, 11], 2, &mut [0; 16], out));
        with(&[0; 4], |out| characteristic_polynomial(&[2, -3, 7, 5, 11, -13, 17, 19, 23], 3, &mut [0; 32], out));
    }
    .to_vec()
}

fn other_calls() -> Vec<(&'static str, String)> {
    pins! {
        with(&[0; 3], |out| solve(&[3, 5, 7, 11], 2, &[13, 17], &mut [0; 16], out));
        with(&[0; 4], |out| solve(&[2, -3, 7, 5, 11, -13, 17, 19, 23], 3, &[1, 2, 3], &mut [0; 32], out));
        with(&[0; 4], |out| adjugate(&[3, 5, 7, 11], 2, &mut [0; 16], out));
        with(&[0; 9], |out| adjugate(&[2, -3, 7, 5, 11, -13, 17, 19, 23], 3, &mut [0; 32], out));
        with(&[Z; 16], |out| nullspace(&[1, 2, 3, 2, 4, 6], 2, 3, &mut [Z; 16], out));
        with(&[0; 16], |out| nullspace_integer(&[1, 2, 3, 2, 4, 6], 2, 3, &mut [Z; 16], out));
        with(&[0; 16], |out| column_space(&[1, 2, 3, 2, 4, 6], 2, 3, &mut [Z; 16], out));
        with(&[Z; 16], |out| row_space(&[1, 2, 3, 2, 4, 6], 2, 3, &mut [Z; 16], out));
        rank_nullity(&[1, 2, 3, 2, 4, 6], 2, 3, &mut [0; 16]);
        with(&[Z; 16], |p| with(&[Z; 16], |basis| solve_general(&[1, 2, 3, 2, 4, 6], 2, 3, &[6, 12], &mut [Z; 16], p, basis)));
        with(&[Z; 16], |p| with(&[Z; 16], |basis| solve_general(&[1, 2, 3, 2, 4, 6], 2, 3, &[6, 13], &mut [Z; 16], p, basis)));
        with(&[Z; 16], |out| least_squares_exact(&[1, 1, 1, 2, 1, 3], 3, 2, &[1, 2, 2], &mut [0; 16], &mut [0; 32], out));
        residual_exact(&[1, 1, 1, 2, 1, 3], 3, 2, &[1, 2, 2], &[Fraction::new(2, 3).unwrap(), Fraction::new(1, 2).unwrap()], &mut [Z; 8]);
        with(&[Z; 16], |out| projection_matrix(&[1, 1, 1, 2, 1, 3], 3, 2, &mut [0; 16], &mut [Z; 32], out));
    }
    .to_vec()
}

fn calls() -> String {
    let mut out = String::new();
    for (call, result) in [first_calls(), other_calls()].concat() {
        let call: Vec<&str> = call.split_whitespace().collect();
        out += &(call.join(" ") + "\t" + &result + "\n");
    }
    out
}

#[test]
fn the_plain_calls_and_their_bits_are_unchanged() {
    let path = "tests/data/plain_api.tsv"; // cargo test runs in the package root
    if std::env::var_os("WRITE_PINS").is_some() {
        std::fs::write(path, calls()).unwrap();
    }
    let changed = changes(&std::fs::read_to_string(path).unwrap(), &calls());
    assert!(changed.is_empty(), "{}", changed.join("\n"));
}

#[test]
fn a_changed_or_absent_call_is_named() {
    assert_eq!(changes("f(1)\t2\n", "f(1)\t2\ng(1)\t3\n"), [""; 0]);
    for new in ["f(1)\t3\n", ""] {
        assert!(changes("f(1)\t2\n", new)[0].starts_with("f(1): was 2"));
    }
}
