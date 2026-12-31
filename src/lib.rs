//! Exact linear algebra for small integer matrices: determinant, adjugate, characteristic polynomial, rank, reduced row echelon form and the solution of a linear system over one common denominator. `no_std`, no allocation, no rounding.
//!
//! Use it when a matrix has whole-number entries and you need an answer that is exactly right, on a
//! device with no heap memory.
//!
//! # What you can do with it
//!
//! - [`determinant::determinant`]: the [determinant](https://en.wikipedia.org/wiki/Determinant) of a square matrix.
//! - [`solve::solve`]: the exact solution of a [linear system](https://en.wikipedia.org/wiki/System_of_linear_equations).
//! - [`solve::adjugate`]: the [adjugate](https://en.wikipedia.org/wiki/Adjugate_matrix) of a square matrix.
//! - [`rank`]: the [rank](https://en.wikipedia.org/wiki/Rank_(linear_algebra)) of a matrix.
//! - [`rref`]: the [reduced row echelon form](https://en.wikipedia.org/wiki/Row_echelon_form) with exact fractions.
//! - [`polynomial::characteristic_polynomial`]: the [characteristic polynomial](https://en.wikipedia.org/wiki/Characteristic_polynomial) of a square matrix.
//! - [`inverse`]: the exact inverse, matrix power and exact definiteness test.
//! - [`spaces`]: null space, column and row space, general solution and exact least squares.
//!
//! The `_f32` forms take `f32`. The `_ratio` forms take integers and exact ratios ([`ExactNumber`]).
//!
//! `PLAN.md` lists the functions that follow.
//!
//! For a system without the standard library, add this line to `Cargo.toml`:
//!
//! ```toml
//! ricemath-linalg-small = { version = "0.1.0", default-features = false }
//! ```
//!
//! The `std` feature enables standard-library support; the crate uses it by default.
#![no_std]
#![forbid(unsafe_code)]

pub mod determinant;
pub mod echelon;
mod error;
pub mod inverse;
mod number;
pub mod polynomial;
pub mod solve;
pub mod spaces;
mod wide;

pub use echelon::{Fraction, rank, rref};
pub use number::ExactNumber;

/// The former name of [`Fraction`], the exact fraction type of the shared number crate.
///
/// ```
/// #![allow(deprecated)]
/// use ricemath_linalg_small::{Fraction, Ratio};
/// let x: Ratio = Fraction::ONE;
/// assert_eq!(x.numer(), 1);
/// ```
#[deprecated(
    since = "0.2.0",
    note = "use `Fraction`, the shared exact fraction type"
)]
pub type Ratio = Fraction;
pub use error::Error;
