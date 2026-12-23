package linalgsmall

import "math/big"

// Ratio is a rational entry of a reduced row echelon form. Values that Rref
// returns have a positive denominator and no common factor; zero is 0/1. The
// caller supplies an output buffer; Rref ignores its initial values. A Ratio
// has no unit and the functions never change the integers it points to.
type Ratio struct {
	Numerator, Denominator *big.Int
}

type lengthRule struct {
	name            string
	good            bool
	expected, found int
}

// firstLength returns the error of the first rule that is not good.
func firstLength(rules ...lengthRule) error {
	for _, r := range rules {
		if !r.good {
			return &LengthError{Name: r.name, Expected: r.expected, Found: r.found}
		}
	}
	return nil
}

func zeroRatio() Ratio { return Ratio{Numerator: new(big.Int), Denominator: big.NewInt(1)} }

func shapeError(rows, columns int) error {
	if err := nonNegative("rows", rows); err != nil {
		return err
	}
	return nonNegative("columns", columns)
}

// Rank returns the rank over the rationals of the rows by columns integer
// matrix a, stored row by row: the number of rows that do not depend on the
// other rows. A matrix with either dimension zero has rank zero. It uses
// integer fraction-free elimination; the result is a count and has no unit.
//
// work holds at least rows*columns items; its content after the call has no
// meaning and extra items are unchanged.
//
// Errors: *InvalidInputError (ErrInvalidInput) for a negative dimension;
// *LengthError (ErrLength) naming a or work; *OverflowError (ErrOverflow)
// when the shape does not fit in int or an exact value does not fit in 128 bits.
func Rank(a []int64, rows, columns int, work []big.Int) (int, error) {
	if err := shapeError(rows, columns); err != nil {
		return 0, err
	}
	c := &checked{function: "rank"}
	size, ok := mulSize(rows, columns)
	if !ok {
		return 0, c.overflow()
	}
	if err := firstLength(
		lengthRule{name: "a", good: len(a) == size, expected: size, found: len(a)},
		lengthRule{name: "work", good: len(work) >= size, expected: size, found: len(work)},
	); err != nil {
		return 0, err
	}
	if size == 0 {
		return 0, nil
	}
	m := work[:size]
	for i, v := range a {
		m[i].SetInt64(v)
	}
	pivots := 0
	previous := big.NewInt(1)
	for col := 0; col < columns && pivots < rows; col++ {
		found := pivotRow(m, columns, rows, pivots, col)
		if found < 0 {
			continue
		}
		swapRows(m, columns, pivots, found)
		prow := m[pivots*columns : (pivots+1)*columns]
		pivot := new(big.Int).Set(&prow[col])
		for r := pivots + 1; r < rows; r++ {
			row := m[r*columns : (r+1)*columns]
			bareissStep(c, row, prow, col, col+1, pivot, previous)
			row[col].SetInt64(0)
			if c.bad {
				return 0, c.err()
			}
		}
		previous = pivot
		pivots++
	}
	return pivots, nil
}

// Rref writes the reduced row echelon form over the rationals of the rows by
// columns integer matrix a to out (row by row) and returns its rank: a
// staircase shape in which each pivot is 1. Each fraction is reduced with a
// positive denominator. A matrix with either dimension zero has rank zero. The
// result has no unit.
//
// out holds at least rows*columns entries; its initial values are ignored and
// extra entries are unchanged. After a length or shape error out is unchanged;
// after an overflow its entries have no meaning.
//
// Errors: *InvalidInputError (ErrInvalidInput) for a negative dimension;
// *LengthError (ErrLength) naming a or out; *OverflowError (ErrOverflow) when
// the shape does not fit in int or an exact value does not fit in 128 bits.
func Rref(a []int64, rows, columns int, out []Ratio) (int, error) {
	if err := shapeError(rows, columns); err != nil {
		return 0, err
	}
	c := &checked{function: "rref"}
	size, ok := mulSize(rows, columns)
	if !ok {
		return 0, c.overflow()
	}
	if err := firstLength(
		lengthRule{name: "a", good: len(a) == size, expected: size, found: len(a)},
		lengthRule{name: "out", good: len(out) >= size, expected: size, found: len(out)},
	); err != nil {
		return 0, err
	}
	if size == 0 {
		return 0, nil
	}
	m := out[:size]
	for i, v := range a {
		m[i] = Ratio{Numerator: big.NewInt(v), Denominator: big.NewInt(1)}
	}
	pivots := 0
	for col := 0; col < columns && pivots < rows; col++ {
		found := -1
		for r := pivots; r < rows; r++ {
			if m[r*columns+col].Numerator.Sign() != 0 {
				found = r
				break
			}
		}
		if found < 0 {
			continue
		}
		for j := 0; j < columns; j++ {
			m[pivots*columns+j], m[found*columns+j] = m[found*columns+j], m[pivots*columns+j]
		}
		prow := m[pivots*columns : (pivots+1)*columns]
		pivot := prow[col]
		for j := col; j < columns; j++ {
			prow[j] = ratioProduct(c, prow[j], pivot, true)
		}
		for r := 0; r < rows; r++ {
			if r != pivots {
				reduceRow(c, m[r*columns:(r+1)*columns], prow, col)
			}
			if c.bad {
				return 0, c.err()
			}
		}
		pivots++
	}
	return pivots, nil
}

// reduceRow eliminates a pivot column from one rational row.
func reduceRow(c *checked, row, pivot []Ratio, col int) {
	factor := row[col]
	if factor.Numerator.Sign() == 0 {
		return
	}
	for j := col + 1; j < len(row); j++ {
		row[j] = ratioDifference(c, row[j], ratioProduct(c, factor, pivot[j], false))
	}
	row[col] = zeroRatio()
}

// ratioOf reduces a fraction and puts its sign in the numerator.
func ratioOf(c *checked, n, d *big.Int) Ratio {
	if d.Sign() == 0 {
		c.bad = true
		return zeroRatio()
	}
	if n.Sign() == 0 {
		return zeroRatio()
	}
	common := gcd(n, d)
	num := new(big.Int).Quo(new(big.Int).Abs(n), common)
	if (n.Sign() < 0) != (d.Sign() < 0) {
		num.Neg(num)
	}
	den := new(big.Int).Quo(new(big.Int).Abs(d), common)
	return Ratio{Numerator: c.fit(num), Denominator: c.fit(den)}
}

// ratioProduct multiplies fractions, or divides them, with cross cancellation
// before the products.
func ratioProduct(c *checked, a, b Ratio, invert bool) Ratio {
	n, d := b.Numerator, b.Denominator
	if invert {
		n, d = b.Denominator, b.Numerator
	}
	if d.Sign() == 0 {
		c.bad = true
		return zeroRatio()
	}
	left := gcd(a.Numerator, d)
	right := gcd(n, a.Denominator)
	numerator := c.mul(c.quo(a.Numerator, left), c.quo(n, right))
	denominator := c.mul(c.quo(a.Denominator, right), c.quo(d, left))
	return ratioOf(c, numerator, denominator)
}

// ratioDifference subtracts reduced fractions using the least common denominator.
func ratioDifference(c *checked, a, b Ratio) Ratio {
	common := c.fit(gcd(a.Denominator, b.Denominator))
	left := c.mul(a.Numerator, c.quo(b.Denominator, common))
	right := c.mul(b.Numerator, c.quo(a.Denominator, common))
	numerator := c.sub(left, right)
	// Cancel any factor shared with the denominator gcd before the denominator.
	cancel := gcd(numerator, common)
	denominator := c.mul(c.quo(a.Denominator, common), c.quo(b.Denominator, cancel))
	return ratioOf(c, c.quo(numerator, cancel), denominator)
}
