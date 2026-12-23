package linalgsmall

import (
	"math"
	"math/big"
)

// Solve solves the n by n system A x = b exactly, with a stored row by row. It
// writes the numerators of x to out and returns the common denominator d, so
// x[i] = out[i] / d. The method is the fraction-free Gauss-Jordan elimination
// of Bareiss. The denominator is positive and out and d have no common factor.
// The values have no unit. For n = 0 the result is 1.
//
// work holds at least n*(n+1) items and out at least n; out is unchanged when
// an error occurs before the end.
//
// Errors: *InvalidInputError (ErrInvalidInput) for a negative n; *LengthError
// (ErrLength) naming a, b, work or out; *SingularError (ErrSingular) when the
// determinant is 0; *OverflowError (ErrOverflow) when a size or an exact value
// does not fit.
func Solve(a []int64, n int, b []int64, work, out []big.Int) (*big.Int, error) {
	if err := nonNegative("n", n); err != nil {
		return nil, err
	}
	c := &checked{function: "solve"}
	size, ok := mulSize(n, n)
	if !ok || n == math.MaxInt {
		return nil, c.overflow()
	}
	w := n + 1
	total, ok := mulSize(n, w)
	if !ok {
		return nil, c.overflow()
	}
	if err := firstLength(
		lengthRule{name: "a", good: len(a) == size, expected: size, found: len(a)},
		lengthRule{name: "b", good: len(b) == n, expected: n, found: len(b)},
		lengthRule{name: "work", good: len(work) >= total, expected: total, found: len(work)},
		lengthRule{name: "out", good: len(out) >= n, expected: n, found: len(out)},
	); err != nil {
		return nil, err
	}
	if n == 0 {
		return big.NewInt(1), nil
	}
	m := work[:total]
	for i := 0; i < n; i++ {
		for j := 0; j < n; j++ {
			m[i*w+j].SetInt64(a[i*n+j])
		}
		m[i*w+n].SetInt64(b[i])
	}
	previous := big.NewInt(1)
	for k := 0; k < n; k++ {
		row := pivotRow(m, w, n, k, k)
		if row < 0 {
			return nil, &SingularError{}
		}
		swapRows(m, w, k, row)
		pivot := new(big.Int).Set(&m[k*w+k])
		for r := 0; r < n; r++ {
			if r == k {
				continue
			}
			bareissStep(c, m[r*w:(r+1)*w], m[k*w:(k+1)*w], k, 0, pivot, previous)
			if c.bad {
				return nil, c.err()
			}
		}
		previous = pivot
	}
	return finishSolve(c, m, w, previous, out)
}

// finishSolve divides the numerators and the denominator by their common factor.
func finishSolve(c *checked, m []big.Int, w int, previous *big.Int, out []big.Int) (*big.Int, error) {
	n := w - 1
	divisor := new(big.Int).Abs(previous)
	for r := 0; r < n; r++ {
		divisor = gcd(divisor, &m[r*w+n])
	}
	c.fit(divisor)
	sign := big.NewInt(1)
	if previous.Sign() < 0 {
		sign = big.NewInt(-1)
	}
	for r := 0; r < n; r++ {
		m[r*w+n].Set(c.mul(c.quo(&m[r*w+n], divisor), sign))
	}
	den := c.mul(c.quo(previous, divisor), sign)
	if err := c.err(); err != nil {
		return nil, err
	}
	for r := 0; r < n; r++ {
		out[r].Set(&m[r*w+n])
	}
	return den, nil
}

// Adjugate writes the adjugate of the n by n matrix a (row by row) to out, row
// by row: the transpose of the cofactor matrix, so a times out is det(a) times
// the identity. Each cofactor is the exact determinant of an (n-1) by (n-1)
// minor with a sign. The values have no unit. For n = 0 nothing is written.
//
// work holds at least n*n items and out at least n*n.
//
// Errors: *InvalidInputError (ErrInvalidInput) for a negative n; *LengthError
// (ErrLength) naming a, work or out; *OverflowError (ErrOverflow) when a size
// or an exact value does not fit in 128 bits.
func Adjugate(a []int64, n int, work, out []big.Int) error {
	if err := nonNegative("n", n); err != nil {
		return err
	}
	c := &checked{function: "adjugate"}
	size, ok := mulSize(n, n)
	if !ok {
		return c.overflow()
	}
	if err := firstLength(
		lengthRule{name: "a", good: len(a) == size, expected: size, found: len(a)},
		lengthRule{name: "work", good: len(work) >= size, expected: size, found: len(work)},
		lengthRule{name: "out", good: len(out) >= size, expected: size, found: len(out)},
	); err != nil {
		return err
	}
	if n == 0 {
		return nil
	}
	minor := work[:(n-1)*(n-1)]
	for index := 0; index < size; index++ {
		i, j := index/n, index%n
		// The cofactor of the item in row j and column i.
		fillMinor(minor, a, n, j, i)
		d := bareissDeterminant(c, minor, n-1)
		if (i+j)%2 == 1 {
			d = c.neg(d)
		}
		if err := c.err(); err != nil {
			return err
		}
		out[index].Set(d)
	}
	return nil
}

// fillMinor copies a without row skipRow and column skipCol into minor.
func fillMinor(minor []big.Int, a []int64, n, skipRow, skipCol int) {
	slot := 0
	for r := 0; r < n; r++ {
		for col := 0; col < n; col++ {
			if r != skipRow && col != skipCol {
				minor[slot].SetInt64(a[r*n+col])
				slot++
			}
		}
	}
}
