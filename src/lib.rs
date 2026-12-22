//! Exact linear algebra for small integer matrices: determinant, adjugate, characteristic polynomial, rank, reduced row echelon form and the solution of a linear system over one common denominator. `no_std`, no allocation, no rounding.
//!
//! The seed has `determinant::determinant`. `PLAN.md` lists the functions that follow.
#![no_std]
#![forbid(unsafe_code)]

pub mod determinant;
pub mod echelon;
mod error;
pub mod polynomial;
pub mod solve;

pub use echelon::{Ratio, rank, rref};
pub use error::Error;
