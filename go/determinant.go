package linalgsmall

import (
	"math"
	"math/big"
)

var (
	minInt128 = new(big.Int).Neg(new(big.Int).Lsh(big.NewInt(1), 127))
	maxInt128 = new(big.Int).Sub(new(big.Int).Lsh(big.NewInt(1), 127), big.NewInt(1))
)

// checked does exact arithmetic with the range of a signed 128-bit integer.
// An operation whose result does not fit sets bad; the caller reads it later.
type checked struct {
	function string
	bad      bool
}

func (c *checked) fit(z *big.Int) *big.Int {
	if z.Cmp(minInt128) < 0 || z.Cmp(maxInt128) > 0 {
		c.bad = true
	}
	return z
}

func (c *checked) mul(x, y *big.Int) *big.Int { return c.fit(new(big.Int).Mul(x, y)) }
func (c *checked) add(x, y *big.Int) *big.Int { return c.fit(new(big.Int).Add(x, y)) }
func (c *checked) sub(x, y *big.Int) *big.Int { return c.fit(new(big.Int).Sub(x, y)) }
func (c *checked) neg(x *big.Int) *big.Int    { return c.fit(new(big.Int).Neg(x)) }

func (c *checked) quo(x, y *big.Int) *big.Int {
	if y.Sign() == 0 {
		c.bad = true
		return new(big.Int)
	}
	return c.fit(new(big.Int).Quo(x, y))
}

func (c *checked) err() error {
	if c.bad {
		return &OverflowError{Function: c.function}
	}
	return nil
}

func (c *checked) overflow() error {
	c.bad = true
	return c.err()
}

// gcd returns the greatest common divisor of the magnitudes of x and y.
func gcd(x, y *big.Int) *big.Int {
	return new(big.Int).GCD(nil, nil, new(big.Int).Abs(x), new(big.Int).Abs(y))
}

// mulSize multiplies two sizes and reports false when the product overflows int.
func mulSize(a, b int) (int, bool) {
	if a == 0 || b == 0 {
		return 0, true
	}
	if a > math.MaxInt/b {
		return 0, false
	}
	return a * b, true
}

func nonNegative(name string, v int) error {
	if v < 0 {
		return &InvalidInputError{Name: name, Reason: "must not be negative"}
	}
	return nil
}

func swapRows(m []big.Int, n, i, j int) {
	if i == j {
		return
	}
	for c := 0; c < n; c++ {
		tmp := new(big.Int).Set(&m[i*n+c])
		m[i*n+c].Set(&m[j*n+c])
		m[j*n+c].Set(tmp)
	}
}

// pivotRow returns the first row from start with a nonzero item in column k, or -1.
func pivotRow(m []big.Int, w, rows, start, k int) int {
	for r := start; r < rows; r++ {
		if m[r*w+k].Sign() != 0 {
			return r
		}
	}
	return -1
}

// bareissStep sets r[j] = (r[j] pivot - r[k] p[j]) / previous for j >= from.
func bareissStep(c *checked, r, p []big.Int, k, from int, pivot, previous *big.Int) {
	factor := new(big.Int).Set(&r[k])
	for j := from; j < len(r); j++ {
		left := c.mul(&r[j], pivot)
		right := c.mul(factor, &p[j])
		r[j].Set(c.quo(c.sub(left, right), previous))
	}
}

// bareissDeterminant destroys the n by n matrix m and returns its determinant.
func bareissDeterminant(c *checked, m []big.Int, n int) *big.Int {
	if n == 0 {
		return big.NewInt(1)
	}
	negative := false
	previous := big.NewInt(1)
	for k := 0; k < n; k++ {
		row := pivotRow(m, n, n, k, k)
		if row < 0 {
			return new(big.Int)
		}
		if row > k {
			swapRows(m, n, k, row)
			negative = !negative
		}
		pivot := new(big.Int).Set(&m[k*n+k])
		for r := k + 1; r < n; r++ {
			bareissStep(c, m[r*n:(r+1)*n], m[k*n:(k+1)*n], k, k+1, pivot, previous)
			if c.bad {
				return new(big.Int)
			}
		}
		previous = pivot
	}
	if negative {
		return c.neg(previous)
	}
	return previous
}

// Determinant returns the exact determinant of the n by n matrix a, stored
// row by row. The method is the fraction-free elimination of Bareiss:
// every division is exact and every step is a minor of a. The result has no
// unit. The determinant of the 0 by 0 matrix is 1.
//
// work holds at least n*n items; its content after the call has no meaning.
//
// Errors: *InvalidInputError (ErrInvalidInput) for a negative n; *LengthError
// (ErrLength) when a does not have n*n items or work has fewer; *OverflowError
// (ErrOverflow) when n*n does not fit in int or an exact value does not fit in
// 128 bits.
func Determinant(a []int64, n int, work []big.Int) (*big.Int, error) {
	if err := nonNegative("n", n); err != nil {
		return nil, err
	}
	c := &checked{function: "determinant"}
	size, ok := mulSize(n, n)
	if !ok {
		return nil, c.overflow()
	}
	if len(a) != size {
		return nil, &LengthError{Name: "a", Expected: size, Found: len(a)}
	}
	if len(work) < size {
		return nil, &LengthError{Name: "work", Expected: size, Found: len(work)}
	}
	m := work[:size]
	for i, v := range a {
		m[i].SetInt64(v)
	}
	d := bareissDeterminant(c, m, n)
	if err := c.err(); err != nil {
		return nil, err
	}
	return d, nil
}
