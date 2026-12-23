// Package linalgsmallcgo is the optional cgo package of the Go module. It calls
// the Rust code of ricemath-linalg-small through its C library, so a Go user
// who needs the exact Rust results can have them. The pure Go package
// linalgsmall is the default: it needs no C compiler and no library.
//
// This package needs cgo and the static library
// target/release/libricemath_linalg_small_capi.a. Build the library first with
// "cargo build --release -p ricemath-linalg-small-capi". With CGO_ENABLED=0
// only this comment is built.
//
// It covers the 6 functions that the C header declares: Determinant, Solve,
// Adjugate, Rank, Rref and CharacteristicPolynomial (the Rust functions
// determinant, solve, adjugate, rank, rref and characteristic_polynomial). The
// names and signatures are those of package linalgsmall, and so are the errors.
// Every function of the Rust crate has a C function, so none stays in the pure
// Go package only.
//
// The work argument sets only the size of the scratch space. The C library
// keeps no state and uses no Go memory after a call returns.
package linalgsmallcgo
