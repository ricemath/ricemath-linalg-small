//go:build cgo

package linalgsmallcgo

/*
#cgo CFLAGS: -I${SRCDIR}/../../capi/include
#cgo LDFLAGS: ${SRCDIR}/../../target/release/libricemath_linalg_small_capi.a -ldl -lpthread -lm
#include "ricemath_linalg_small.h"
*/
import "C"

import (
	"fmt"
	"math/big"
	"unsafe"

	linalgsmall "github.com/ricemath/ricemath-linalg-small/go"
)

// singularReason is the reason of the C status for a singular solve.
const singularReason = "the matrix is singular"

// lengths maps an argument name to its expected and found length.
type lengths map[string][2]int

// ptr returns the address of the first item of s, or nil for an empty slice.
// It is the only use of unsafe: T and U have the same layout at the C boundary.
func ptr[T, U any](s []T) *U {
	if len(s) == 0 {
		return nil
	}
	return (*U)(unsafe.Pointer(&s[0]))
}

func nonNegative(name string, v int) error {
	if v < 0 {
		return &linalgsmall.InvalidInputError{Name: name, Reason: "must not be negative"}
	}
	return nil
}

func shapeError(rows, columns int) error {
	if err := nonNegative("rows", rows); err != nil {
		return err
	}
	return nonNegative("columns", columns)
}

// scratch returns a scratch buffer for items 16-byte items.
func scratch(items int) C.rm_linalgsmall_buffer {
	b := make([]C.uint8_t, 16*items+15)
	return C.rm_linalgsmall_buffer{data: &b[0], len: C.size_t(len(b))}
}

func matrix(a []int64, rows, columns int) C.rm_linalgsmall_matrix {
	return C.rm_linalgsmall_matrix{
		data: ptr[int64, C.int64_t](a), len: C.size_t(len(a)),
		rows: C.size_t(rows), columns: C.size_t(columns),
	}
}

func text(b []C.uint8_t) string {
	out := make([]byte, 0, len(b))
	for _, c := range b {
		if c == 0 {
			break
		}
		out = append(out, byte(c))
	}
	return string(out)
}

// statusError maps a C status and its detail to an error of package linalgsmall.
func statusError(status C.int32_t, d *C.rm_linalgsmall_detail, l lengths) error {
	name, reason := text(d.argument[:]), text(d.reason[:])
	switch status {
	case 0:
		return nil
	case 1:
		if name == "a" && reason == singularReason {
			return &linalgsmall.SingularError{}
		}
		return &linalgsmall.InvalidInputError{Name: name, Reason: reason}
	case 2:
		return &linalgsmall.LengthError{Name: name, Expected: l[name][0], Found: l[name][1]}
	case 3:
		return &linalgsmall.OverflowError{Function: name}
	case 4:
		return &linalgsmall.InvalidInputError{Name: name, Reason: reason}
	default:
		return fmt.Errorf("linalgsmallcgo: internal error: %s", reason)
	}
}

func fromInteger(z C.rm_linalgsmall_integer) *big.Int {
	r := new(big.Int).SetInt64(int64(z.high))
	r.Lsh(r, 64)
	return r.Add(r, new(big.Int).SetUint64(uint64(z.low)))
}

func integers(n int) ([]C.rm_linalgsmall_integer, C.rm_linalgsmall_integers) {
	s := make([]C.rm_linalgsmall_integer, n)
	return s, C.rm_linalgsmall_integers{data: ptr[C.rm_linalgsmall_integer, C.rm_linalgsmall_integer](s), len: C.size_t(n)}
}

// store copies the first n C integers to dst.
func store(dst []big.Int, src []C.rm_linalgsmall_integer, n int) {
	for i := 0; i < n && i < len(src) && i < len(dst); i++ {
		dst[i].Set(fromInteger(src[i]))
	}
}

// Determinant is determinant of the Rust crate: the exact determinant of the n
// by n matrix a. work sets the scratch size and needs n*n items.
func Determinant(a []int64, n int, work []big.Int) (*big.Int, error) {
	if err := nonNegative("n", n); err != nil {
		return nil, err
	}
	var res C.rm_linalgsmall_integer
	var d C.rm_linalgsmall_detail
	st := C.rm_linalgsmall_determinant(matrix(a, n, n), scratch(len(work)), &res, &d)
	if err := statusError(st, &d, lengths{"a": {n * n, len(a)}, "work": {n * n, len(work)}}); err != nil {
		return nil, err
	}
	return fromInteger(res), nil
}

// Solve is solve of the Rust crate: it solves A x = b, writes the numerators
// to out and returns the common denominator. out is unchanged on an error.
func Solve(a []int64, n int, b []int64, work, out []big.Int) (*big.Int, error) {
	if err := nonNegative("n", n); err != nil {
		return nil, err
	}
	vals, cout := integers(len(out))
	var res C.rm_linalgsmall_integer
	var d C.rm_linalgsmall_detail
	in := C.rm_linalgsmall_input{data: ptr[int64, C.int64_t](b), len: C.size_t(len(b))}
	st := C.rm_linalgsmall_solve(matrix(a, n, n), in, scratch(len(work)+len(out)), cout, &res, &d)
	l := lengths{"a": {n * n, len(a)}, "b": {n, len(b)}, "work": {n * (n + 1), len(work)}, "out": {n, len(out)}}
	if err := statusError(st, &d, l); err != nil {
		return nil, err
	}
	store(out, vals, n)
	return fromInteger(res), nil
}

// Adjugate is adjugate of the Rust crate: it writes the adjugate of a to out.
func Adjugate(a []int64, n int, work, out []big.Int) error {
	if err := nonNegative("n", n); err != nil {
		return err
	}
	vals, cout := integers(len(out))
	var d C.rm_linalgsmall_detail
	st := C.rm_linalgsmall_adjugate(matrix(a, n, n), scratch(len(work)+len(out)), cout, &d)
	l := lengths{"a": {n * n, len(a)}, "work": {n * n, len(work)}, "out": {n * n, len(out)}}
	if err := statusError(st, &d, l); err != nil {
		return err
	}
	store(out, vals, n*n)
	return nil
}

// Rank is rank of the Rust crate: the rank of the rows by columns matrix a.
func Rank(a []int64, rows, columns int, work []big.Int) (int, error) {
	if err := shapeError(rows, columns); err != nil {
		return 0, err
	}
	var res C.size_t
	var d C.rm_linalgsmall_detail
	st := C.rm_linalgsmall_rank(matrix(a, rows, columns), scratch(len(work)), &res, &d)
	l := lengths{"a": {rows * columns, len(a)}, "work": {rows * columns, len(work)}}
	if err := statusError(st, &d, l); err != nil {
		return 0, err
	}
	return int(res), nil
}

// Rref is rref of the Rust crate: it writes the reduced row echelon form of a
// to out and returns the rank.
func Rref(a []int64, rows, columns int, out []linalgsmall.Ratio) (int, error) {
	if err := shapeError(rows, columns); err != nil {
		return 0, err
	}
	vals := make([]C.rm_linalgsmall_rational, len(out))
	cout := C.rm_linalgsmall_rationals{data: ptr[C.rm_linalgsmall_rational, C.rm_linalgsmall_rational](vals), len: C.size_t(len(vals))}
	var res C.size_t
	var d C.rm_linalgsmall_detail
	st := C.rm_linalgsmall_rref(matrix(a, rows, columns), scratch(2*len(a)), cout, &res, &d)
	l := lengths{"a": {rows * columns, len(a)}, "out": {rows * columns, len(out)}}
	if err := statusError(st, &d, l); err != nil {
		return 0, err
	}
	for i := 0; i < rows*columns && i < len(vals); i++ {
		out[i] = linalgsmall.Ratio{Numerator: fromInteger(vals[i].numerator), Denominator: fromInteger(vals[i].denominator)}
	}
	return int(res), nil
}

// CharacteristicPolynomial is characteristic_polynomial of the Rust crate: it
// writes the coefficients of det(xI - A) to out, highest power first.
func CharacteristicPolynomial(a []int64, n int, work, out []big.Int) error {
	if err := nonNegative("n", n); err != nil {
		return err
	}
	vals, cout := integers(len(out))
	var d C.rm_linalgsmall_detail
	st := C.rm_linalgsmall_characteristic_polynomial(matrix(a, n, n), scratch(len(work)+len(out)), cout, &d)
	l := lengths{"a": {n * n, len(a)}, "work": {2 * n * n, len(work)}, "out": {n + 1, len(out)}}
	if err := statusError(st, &d, l); err != nil {
		return err
	}
	store(out, vals, n+1)
	return nil
}
