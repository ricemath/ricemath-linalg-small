package linalgsmall

import "math/big"

func emptyMatrix() error { return &InvalidInputError{Name: "a", Reason: "must not be empty"} }

// toRat turns a Ratio into a big.Rat. It does not change r.
func toRat(r Ratio) *big.Rat { return new(big.Rat).SetFrac(r.Numerator, r.Denominator) }

// setRatio writes the reduced fraction x to dst. It does not keep x.
func setRatio(dst *Ratio, x *big.Rat) {
	dst.Numerator = new(big.Int).Set(x.Num())
	dst.Denominator = new(big.Int).Set(x.Denom())
}

// fits reports whether the numerator and the denominator of x fit in 128 bits.
func fits(c *checked, x *big.Rat) {
	c.fit(x.Num())
	c.fit(x.Denom())
}

// squareCheck checks the shape and the length of a square matrix a and of out.
func squareCheck(a []int64, n, outLen int, c *checked) (int, error) {
	if err := nonNegative("n", n); err != nil {
		return 0, err
	}
	if n == 0 {
		return 0, &InvalidInputError{Name: "n", Reason: "must not be empty"}
	}
	size, ok := mulSize(n, n)
	if !ok {
		return 0, c.overflow()
	}
	err := firstLength(
		lengthRule{name: "a", good: len(a) == size, expected: size, found: len(a)},
		lengthRule{name: "out", good: outLen >= size, expected: size, found: outLen},
	)
	return size, err
}

// Inverse writes the exact inverse of the n by n integer matrix a to out, row
// by row, as reduced fractions. It uses the reduced row echelon form of [A | I].
// The result has no unit.
//
// out holds at least n*n entries; extra entries are unchanged. After an error
// out has no meaning.
//
// Errors: *InvalidInputError (ErrInvalidInput) for n of 0 or less; *LengthError
// (ErrLength) naming a or out; *SingularError (ErrSingular) when a pivot is
// missing; *OverflowError (ErrOverflow) when a value does not fit in 128 bits.
func Inverse(a []int64, n int, out []Ratio) error {
	c := &checked{function: "inverse"}
	if _, err := squareCheck(a, n, len(out), c); err != nil {
		return err
	}
	w := 2 * n
	aug := make([]int64, n*w)
	for i := 0; i < n; i++ {
		copy(aug[i*w:i*w+n], a[i*n:(i+1)*n])
		aug[i*w+n+i] = 1
	}
	m := make([]Ratio, n*w)
	if _, err := Rref(aug, n, w, m); err != nil {
		return err
	}
	one := big.NewInt(1)
	for i := 0; i < n; i++ {
		p := m[i*w+i]
		if p.Numerator.Cmp(one) != 0 || p.Denominator.Cmp(one) != 0 {
			return &SingularError{}
		}
	}
	for i := 0; i < n; i++ {
		copy(out[i*n:(i+1)*n], m[i*w+n:(i+1)*w])
	}
	return nil
}

// InverseWithDeterminant writes the inverse of a to out and returns the
// determinant of a. Rules and errors are those of Inverse.
func InverseWithDeterminant(a []int64, n int, out []Ratio) (*big.Int, error) {
	if err := Inverse(a, n, out); err != nil {
		return nil, err
	}
	return Determinant(a, n, make([]big.Int, n*n))
}

// ratMatrix returns the n by n matrix a as big.Rat values.
func ratMatrix(a []int64) []*big.Rat {
	m := make([]*big.Rat, len(a))
	for i, v := range a {
		m[i] = new(big.Rat).SetInt64(v)
	}
	return m
}

// ratMul multiplies the n by n matrices x and y and checks the 128-bit range.
func ratMul(c *checked, x, y []*big.Rat, n int) []*big.Rat {
	z := make([]*big.Rat, n*n)
	for i := 0; i < n; i++ {
		for j := 0; j < n; j++ {
			acc := new(big.Rat)
			for t := 0; t < n; t++ {
				acc.Add(acc, new(big.Rat).Mul(x[i*n+t], y[t*n+j]))
			}
			fits(c, acc)
			z[i*n+j] = acc
		}
	}
	return z
}

// MatrixPower writes a to the integer power power to out, by repeated
// squaring. A negative power uses the inverse. The power 0 gives the identity.
// The result has no unit.
//
// Errors: as Inverse; *SingularError for a negative power of a singular matrix.
func MatrixPower(a []int64, n int, power int64, out []Ratio) error {
	c := &checked{function: "inverse"}
	size, err := squareCheck(a, n, len(out), c)
	if err != nil {
		return err
	}
	base := ratMatrix(a)
	if power < 0 {
		inv := make([]Ratio, size)
		if err := Inverse(a, n, inv); err != nil {
			return err
		}
		for i := range inv {
			base[i] = toRat(inv[i])
		}
	}
	result := make([]*big.Rat, size)
	for i := range result {
		result[i] = new(big.Rat)
		if i/n == i%n {
			result[i].SetInt64(1)
		}
	}
	var e uint64
	if power < 0 {
		e = uint64(-(power + 1)) + 1 //nolint:gosec // -(power+1) is not negative
	} else {
		e = uint64(power) //nolint:gosec // power is not negative
	}
	for e > 0 {
		if e&1 == 1 {
			result = ratMul(c, result, base, n)
		}
		e >>= 1
		if e > 0 {
			base = ratMul(c, base, base, n)
		}
		if c.bad {
			return c.err()
		}
	}
	for i, x := range result {
		setRatio(&out[i], x)
	}
	return nil
}

// Trace returns the sum of the diagonal of the n by n matrix a.
//
// Errors: *InvalidInputError for a negative n; *LengthError naming a;
// *OverflowError when the shape or the sum does not fit.
func Trace(a []int64, n int) (*big.Int, error) {
	if err := nonNegative("n", n); err != nil {
		return nil, err
	}
	c := &checked{function: "inverse"}
	size, ok := mulSize(n, n)
	if !ok {
		return nil, c.overflow()
	}
	if len(a) != size {
		return nil, &LengthError{Name: "a", Expected: size, Found: len(a)}
	}
	t := new(big.Int)
	for i := 0; i < n; i++ {
		t = c.add(t, big.NewInt(a[i*n+i]))
	}
	return t, c.err()
}

// Transpose writes the transpose of the rows by columns matrix a to out
// (columns by rows).
//
// Errors: *InvalidInputError for a negative dimension; *LengthError naming a
// or out; *OverflowError when the shape does not fit in int.
func Transpose(a []int64, rows, columns int, out []int64) error {
	if err := shapeError(rows, columns); err != nil {
		return err
	}
	c := &checked{function: "inverse"}
	size, ok := mulSize(rows, columns)
	if !ok {
		return c.overflow()
	}
	if err := firstLength(
		lengthRule{name: "a", good: len(a) == size, expected: size, found: len(a)},
		lengthRule{name: "out", good: len(out) >= size, expected: size, found: len(out)},
	); err != nil {
		return err
	}
	for i, x := range a {
		out[(i%columns)*rows+i/columns] = x
	}
	return nil
}

// Multiply writes the product of the r by k matrix a and the k by c matrix b to
// out (r by c). The shape is (r, k, c).
//
// Errors: *InvalidInputError for a negative dimension; *LengthError naming a,
// b or out; *OverflowError when a value does not fit in 128 bits.
func Multiply(a, b []int64, r, k, c int, out []big.Int) error {
	for name, v := range map[string]int{"r": r, "k": k, "c": c} {
		if err := nonNegative(name, v); err != nil {
			return err
		}
	}
	ck := &checked{function: "inverse"}
	sa, ok1 := mulSize(r, k)
	sb, ok2 := mulSize(k, c)
	so, ok3 := mulSize(r, c)
	if !ok1 || !ok2 || !ok3 {
		return ck.overflow()
	}
	if err := firstLength(
		lengthRule{name: "a", good: len(a) == sa, expected: sa, found: len(a)},
		lengthRule{name: "b", good: len(b) == sb, expected: sb, found: len(b)},
		lengthRule{name: "out", good: len(out) >= so, expected: so, found: len(out)},
	); err != nil {
		return err
	}
	for i := 0; i < r; i++ {
		for j := 0; j < c; j++ {
			acc := new(big.Int)
			for t := 0; t < k; t++ {
				acc = ck.add(acc, ck.mul(big.NewInt(a[i*k+t]), big.NewInt(b[t*c+j])))
			}
			out[i*c+j].Set(acc)
		}
	}
	return ck.err()
}

// Identity writes the n by n identity matrix to out.
//
// Errors: *InvalidInputError for a negative n; *LengthError naming out;
// *OverflowError when n*n does not fit in int.
func Identity(n int, out []int64) error {
	if err := nonNegative("n", n); err != nil {
		return err
	}
	c := &checked{function: "inverse"}
	size, ok := mulSize(n, n)
	if !ok {
		return c.overflow()
	}
	if len(out) < size {
		return &LengthError{Name: "out", Expected: size, Found: len(out)}
	}
	for i := 0; i < size; i++ {
		out[i] = 0
		if i/n == i%n {
			out[i] = 1
		}
	}
	return nil
}

// IsSymmetric reports whether the n by n matrix a equals its transpose.
//
// Errors: *InvalidInputError for a negative n; *LengthError naming a;
// *OverflowError when n*n does not fit in int.
func IsSymmetric(a []int64, n int) (bool, error) {
	if err := nonNegative("n", n); err != nil {
		return false, err
	}
	c := &checked{function: "inverse"}
	size, ok := mulSize(n, n)
	if !ok {
		return false, c.overflow()
	}
	if len(a) != size {
		return false, &LengthError{Name: "a", Expected: size, Found: len(a)}
	}
	for i := 0; i < n; i++ {
		for j := 0; j < i; j++ {
			if a[i*n+j] != a[j*n+i] {
				return false, nil
			}
		}
	}
	return true, nil
}

// IsPositiveDefiniteExact reports whether a is symmetric positive definite,
// exactly: elimination without row exchange with all pivots above 0.
//
// Errors: as Inverse, without out.
func IsPositiveDefiniteExact(a []int64, n int) (bool, error) {
	c := &checked{function: "inverse"}
	if _, err := squareCheck(a, n, n*n, c); err != nil {
		return false, err
	}
	if sym, _ := IsSymmetric(a, n); !sym {
		return false, nil
	}
	m := ratMatrix(a)
	for k := 0; k < n; k++ {
		if m[k*n+k].Sign() <= 0 {
			return false, nil
		}
		for i := k + 1; i < n; i++ {
			f := new(big.Rat).Quo(m[i*n+k], m[k*n+k])
			for j := k; j < n; j++ {
				m[i*n+j] = new(big.Rat).Sub(m[i*n+j], new(big.Rat).Mul(f, m[k*n+j]))
				fits(c, m[i*n+j])
			}
		}
		if c.bad {
			return false, c.err()
		}
	}
	return true, nil
}
