// Package linalgsmall does exact linear algebra on small integer matrices. It
// calculates the determinant, the solution of a linear system, the adjugate,
// the rank, the reduced row echelon form, and the characteristic polynomial.
// It never rounds, and a solution has one common denominator.
//
// Example:
//
//	a := []int64{2, 1, 1, 3}
//	d, err := linalgsmall.Determinant(a, 2, make([]big.Int, 4))
//	// d is 5 and err is nil.
//
// Every function returns its result and an error. The functions and their
// rules are listed in the README of the go directory and in the function
// register of the repository.
//
// Module path: ricemath.com/linalg-small.
package linalgsmall

// Version is the version of the Rust crate in this repository.
const Version = "0.1.0"
