//! A fraction of this library is the shared `num_core::Fraction`; the limit cases of its use.
#![allow(clippy::unwrap_used, reason = "test code")]

use num_core::Fraction as Shared;
use ricemath_linalg_small::{Error, Fraction, rref, spaces::residual_exact};

/// Take a value of the shared type: it only builds when the types are the same.
fn takes_shared(x: Shared) -> (i128, i128) {
    (x.numer(), x.denom())
}

#[test]
fn rref_entry_is_accepted_as_shared_fraction() {
    let mut out = [Fraction::ZERO; 6];
    assert_eq!(rref(&[2, 0, 1, 0, 0, 0], 2, 3, &mut out), Ok(1));
    assert_eq!(takes_shared(out[2]), (1, 2));
    let sum = out[2].checked_add(Shared::ONE).unwrap();
    assert_eq!(takes_shared(sum), (3, 2));
}

#[test]
fn old_name_is_the_same_type() {
    #[expect(deprecated, reason = "the old name must still build")]
    let old: ricemath_linalg_small::Ratio = Shared::ONE;
    assert_eq!(old, Fraction::ONE);
}

#[test]
fn unreduced_and_negative_denominators_are_reduced_on_input() {
    let x = Fraction::new(2, -4).unwrap();
    assert_eq!(takes_shared(x), (-1, 2));
    assert!(Fraction::new(1, 0).is_none());
    assert!(Fraction::new(1, i128::MIN).is_none());
}

#[test]
fn residual_of_exact_inputs() {
    // A is the identity, b = (1, 2), x = (1/2, 1/2): r = (1/2, 3/2) and |r|^2 = 5/2.
    let half = Fraction::new(1, 2).unwrap();
    let mut out = [Fraction::ZERO; 2];
    let norm = residual_exact(&[1, 0, 0, 1], 2, 2, &[1, 2], &[half, half], &mut out).unwrap();
    assert_eq!(takes_shared(norm), (5, 2));
    assert_eq!(takes_shared(out[1]), (3, 2));
}

#[test]
fn residual_length_error_is_unchanged() {
    let mut out = [Fraction::ZERO; 2];
    let result = residual_exact(&[1, 0, 0, 1], 2, 2, &[1, 2], &[Fraction::ONE], &mut out);
    assert_eq!(
        result,
        Err(Error::Length {
            name: "x",
            expected: 2,
            found: 1
        })
    );
}
