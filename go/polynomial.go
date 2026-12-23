package linalgsmall

import "math/big"

// CharacteristicPolynomial writes the coefficients of det(xI - A) for the n by
// n matrix a (row by row) to out, highest power first, so out[0] is 1 and
// out[n] is (-1)^n times the determinant. The method is the Faddeev-LeVerrier
// recurrence with exact integer division by k: c_k = -trace(A M_k) / k. The
// values have no unit.
//
// work holds at least 2*n*n items and out at least n+1; their content beyond
// the result has no meaning.
//
// Errors: *InvalidInputError (ErrInvalidInput) for a negative n; *LengthError
// (ErrLength) naming a, work or out; *OverflowError (ErrOverflow) when a size
// does not fit in int or an exact value does not fit in 128 bits.
func CharacteristicPolynomial(a []int64, n int, work, out []big.Int) error {
	if err := nonNegative("n", n); err != nil {
		return err
	}
	c := &checked{function: "characteristic_polynomial"}
	size, ok := mulSize(n, n)
	if !ok {
		return c.overflow()
	}
	double, ok := mulSize(size, 2)
	if !ok {
		return c.overflow()
	}
	if len(a) != size {
		return &LengthError{Name: "a", Expected: size, Found: len(a)}
	}
	if len(work) < double {
		return &LengthError{Name: "work", Expected: double, Found: len(work)}
	}
	if len(out) < n+1 {
		return &LengthError{Name: "out", Expected: n + 1, Found: len(out)}
	}
	m, p := work[:size], work[size:double]
	out = out[:n+1]
	for i := range out {
		out[i].SetInt64(0)
	}
	out[0].SetInt64(1)
	if n == 0 {
		return nil
	}
	for i := range m {
		m[i].SetInt64(0)
	}
	for i := 0; i < n; i++ {
		m[i*n+i].SetInt64(1)
	}
	for k := 1; k <= n; k++ {
		multiplyMatrix(c, a, m, p, n)
		coef := c.quo(c.neg(traceOf(c, p, n)), big.NewInt(int64(k)))
		if err := c.err(); err != nil {
			return err
		}
		out[k].Set(coef) //nolint:gosec // out has n+1 items and k <= n
		if k < n {
			nextMatrix(c, m, p, n, coef)
			if err := c.err(); err != nil {
				return err
			}
		}
	}
	return nil
}

// traceOf returns the sum of the diagonal of the n by n matrix p.
func traceOf(c *checked, p []big.Int, n int) *big.Int {
	trace := new(big.Int)
	for i := 0; i < n; i++ {
		trace = c.add(trace, &p[i*n+i])
	}
	return trace
}

// nextMatrix sets m = p + coef * I.
func nextMatrix(c *checked, m, p []big.Int, n int, coef *big.Int) {
	for i := range m {
		m[i].Set(&p[i])
	}
	for i := 0; i < n; i++ {
		m[i*n+i].Set(c.add(&m[i*n+i], coef))
	}
}

// multiplyMatrix sets p = a * m for n by n matrices.
func multiplyMatrix(c *checked, a []int64, m, p []big.Int, n int) {
	for i := 0; i < n; i++ {
		for j := 0; j < n; j++ {
			p[i*n+j].SetInt64(0)
		}
		for k := 0; k < n; k++ {
			aik := big.NewInt(a[i*n+k])
			for j := 0; j < n; j++ {
				sum := c.add(&p[i*n+j], c.mul(aik, &m[k*n+j]))
				p[i*n+j].Set(sum)
			}
		}
	}
}
