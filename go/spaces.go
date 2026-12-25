package linalgsmall

import (
	"errors"
	"math/big"
)

// reduced is a reduced row echelon form with the pivot column of each pivot row.
type reduced struct {
	m      []Ratio
	stride int
	pivots []int
}

// reduce runs Rref on a (rows by stride) and finds the pivot columns.
func reduce(a []int64, rows, stride int) (*reduced, error) {
	m := make([]Ratio, rows*stride)
	rank, err := Rref(a, rows, stride, m)
	if err != nil {
		return nil, err
	}
	r := &reduced{m: m, stride: stride, pivots: make([]int, rank)}
	for i := 0; i < rank; i++ {
		for j := 0; j < stride; j++ {
			if m[i*stride+j].Numerator.Sign() != 0 {
				r.pivots[i] = j
				break
			}
		}
	}
	return r, nil
}

// pivotRowOf returns the pivot row whose pivot is in column col, or -1.
func (r *reduced) pivotRowOf(col int) int {
	for i, p := range r.pivots {
		if p == col {
			return i
		}
	}
	return -1
}

// nullEntry returns entry k of the null space vector of the free column f.
func (r *reduced) nullEntry(f, k int) *big.Rat {
	if k == f {
		return big.NewRat(1, 1)
	}
	if i := r.pivotRowOf(k); i >= 0 {
		return new(big.Rat).Neg(toRat(r.m[i*r.stride+f]))
	}
	return new(big.Rat)
}

// freeColumns lists the columns (below ncols) that have no pivot.
func (r *reduced) freeColumns(ncols int) []int {
	var free []int
	for f := 0; f < ncols; f++ {
		if r.pivotRowOf(f) < 0 {
			free = append(free, f)
		}
	}
	return free
}

// spaceShape checks the shape and the length of a. An empty matrix is an error.
func spaceShape(a []int64, rows, columns int) error {
	if err := shapeError(rows, columns); err != nil {
		return err
	}
	if rows == 0 || columns == 0 {
		return emptyMatrix()
	}
	c := &checked{function: "spaces"}
	size, ok := mulSize(rows, columns)
	if !ok {
		return c.overflow()
	}
	if len(a) != size {
		return &LengthError{Name: "a", Expected: size, Found: len(a)}
	}
	return nil
}

// nullBasis writes the null space basis of r (ncols unknowns) to out.
func (r *reduced) nullBasis(ncols int, out []Ratio) (int, error) {
	free := r.freeColumns(ncols)
	if need := len(free) * ncols; len(out) < need {
		return 0, &LengthError{Name: "out", Expected: need, Found: len(out)}
	}
	for v, f := range free {
		for k := 0; k < ncols; k++ {
			setRatio(&out[v*ncols+k], r.nullEntry(f, k))
		}
	}
	return len(free), nil
}

// Nullspace writes a basis of the null space of the rows by columns matrix a to
// out and returns the number of vectors (the nullity). Each vector has columns
// entries: 1 at a free column f, minus the entry of the reduced row at each
// pivot column, and 0 elsewhere. Vectors follow one after another.
//
// out holds at least nullity*columns entries. The result has no unit.
//
// Errors: *InvalidInputError for a negative or zero dimension; *LengthError
// naming a or out; *OverflowError when a value does not fit in 128 bits.
func Nullspace(a []int64, rows, columns int, out []Ratio) (int, error) {
	if err := spaceShape(a, rows, columns); err != nil {
		return 0, err
	}
	r, err := reduce(a, rows, columns)
	if err != nil {
		return 0, err
	}
	return r.nullBasis(columns, out)
}

// NullspaceInteger writes the null space basis of a with whole numbers: each
// vector times the least common multiple of its denominators, divided by the
// greatest common divisor of its entries. The entry at the free column is
// positive. It returns the number of vectors.
//
// Errors: as Nullspace.
func NullspaceInteger(a []int64, rows, columns int, out []big.Int) (int, error) {
	if err := spaceShape(a, rows, columns); err != nil {
		return 0, err
	}
	r, err := reduce(a, rows, columns)
	if err != nil {
		return 0, err
	}
	free := r.freeColumns(columns)
	if need := len(free) * columns; len(out) < need {
		return 0, &LengthError{Name: "out", Expected: need, Found: len(out)}
	}
	c := &checked{function: "spaces"}
	for v, f := range free {
		lcm := big.NewInt(1)
		for k := 0; k < columns; k++ {
			d := r.nullEntry(f, k).Denom()
			lcm = new(big.Int).Mul(new(big.Int).Quo(lcm, gcd(lcm, d)), d)
			c.fit(lcm)
		}
		g := new(big.Int)
		row := make([]*big.Int, columns)
		for k := range row {
			e := r.nullEntry(f, k)
			row[k] = c.fit(new(big.Int).Mul(e.Num(), new(big.Int).Quo(lcm, e.Denom())))
			g = gcd(g, row[k])
		}
		for k := range row {
			out[v*columns+k].Quo(row[k], g)
		}
	}
	return len(free), c.err()
}

// ColumnSpace writes a basis of the column space of a to out: the pivot columns
// of a itself, each with rows entries one after another. It returns the rank.
//
// out holds at least rank*rows entries.
//
// Errors: as Nullspace.
func ColumnSpace(a []int64, rows, columns int, out []int64) (int, error) {
	if err := spaceShape(a, rows, columns); err != nil {
		return 0, err
	}
	r, err := reduce(a, rows, columns)
	if err != nil {
		return 0, err
	}
	rank := len(r.pivots)
	if need := rank * rows; len(out) < need {
		return 0, &LengthError{Name: "out", Expected: need, Found: len(out)}
	}
	for i, col := range r.pivots {
		for k := 0; k < rows; k++ {
			out[i*rows+k] = a[k*columns+col]
		}
	}
	return rank, nil
}

// RowSpace writes a basis of the row space of a to out: the non-zero rows of
// the reduced row echelon form, columns entries each. It returns the rank.
//
// out holds at least rank*columns entries.
//
// Errors: as Nullspace.
func RowSpace(a []int64, rows, columns int, out []Ratio) (int, error) {
	if err := spaceShape(a, rows, columns); err != nil {
		return 0, err
	}
	r, err := reduce(a, rows, columns)
	if err != nil {
		return 0, err
	}
	rank := len(r.pivots)
	if need := rank * columns; len(out) < need {
		return 0, &LengthError{Name: "out", Expected: need, Found: len(out)}
	}
	copy(out, r.m[:rank*columns])
	return rank, nil
}

// RankNullity returns the rank and the nullity (columns minus rank) of a. A
// matrix with a dimension of 0 has rank 0 and nullity columns.
//
// Errors: as Rank.
func RankNullity(a []int64, rows, columns int) (rank, nullity int, err error) {
	size, _ := mulSize(rows, columns)
	work := make([]big.Int, max(size, 0))
	rank, err = Rank(a, rows, columns, work)
	if err != nil {
		return 0, 0, err
	}
	return rank, columns - rank, nil
}

// GeneralSolution is the result of SolveGeneral. When Consistent is false the
// system has no solution and Nullity is 0.
type GeneralSolution struct {
	Consistent bool
	Nullity    int
}

// SolveGeneral finds the general solution of A x = b: a particular solution
// (free unknowns 0) in particular (columns entries) and the null space basis in
// out (nullity*columns entries). The result is the nullity, or an inconsistent
// system.
//
// Errors: as Nullspace, and *LengthError naming b or particular.
func SolveGeneral(a []int64, rows, columns int, b []int64, particular, out []Ratio) (GeneralSolution, error) {
	if err := spaceShape(a, rows, columns); err != nil {
		return GeneralSolution{}, err
	}
	if len(b) != rows {
		return GeneralSolution{}, &LengthError{Name: "b", Expected: rows, Found: len(b)}
	}
	if len(particular) < columns {
		return GeneralSolution{}, &LengthError{Name: "particular", Expected: columns, Found: len(particular)}
	}
	w := columns + 1
	aug := make([]int64, rows*w)
	for i := 0; i < rows; i++ {
		copy(aug[i*w:i*w+columns], a[i*columns:(i+1)*columns])
		aug[i*w+columns] = b[i]
	}
	r, err := reduce(aug, rows, w)
	if err != nil {
		return GeneralSolution{}, err
	}
	for _, p := range r.pivots {
		if p == columns {
			return GeneralSolution{}, nil
		}
	}
	for j := 0; j < columns; j++ {
		if i := r.pivotRowOf(j); i >= 0 {
			particular[j] = r.m[i*w+columns]
		} else {
			particular[j] = zeroRatio()
		}
	}
	n, err := r.nullBasis(columns, out)
	if err != nil {
		return GeneralSolution{}, err
	}
	return GeneralSolution{Consistent: true, Nullity: n}, nil
}

// gram returns A'A (columns by columns) and A'b when b is not nil. Each value
// must fit in int64.
func gram(a, b []int64, rows, columns int) ([]int64, []int64, error) {
	c := &checked{function: "spaces"}
	g := make([]int64, columns*columns)
	rhs := make([]int64, columns)
	for i := 0; i < columns; i++ {
		for j := 0; j <= columns; j++ {
			acc := new(big.Int)
			for r := 0; r < rows; r++ {
				y := int64(0)
				switch {
				case j < columns:
					y = a[r*columns+j]
				case b != nil:
					y = b[r]
				}
				acc = c.add(acc, c.mul(big.NewInt(a[r*columns+i]), big.NewInt(y)))
			}
			if !acc.IsInt64() {
				return nil, nil, c.overflow()
			}
			if j < columns {
				g[i*columns+j] = acc.Int64()
			} else {
				rhs[i] = acc.Int64()
			}
		}
	}
	return g, rhs, c.err()
}

// LeastSquaresExact writes the exact least-squares solution of A x = b to out
// (columns entries). It solves the normal equations A'A x = A'b. A needs full
// column rank and rows of at least columns.
//
// Errors: as Nullspace; *LengthError naming b; *RankDeficientError
// (ErrRankDeficient) when A has no full column rank; *OverflowError when the
// normal matrix does not fit in int64.
func LeastSquaresExact(a []int64, rows, columns int, b []int64, out []Ratio) error {
	if err := spaceShape(a, rows, columns); err != nil {
		return err
	}
	if err := firstLength(
		lengthRule{name: "b", good: len(b) == rows, expected: rows, found: len(b)},
		lengthRule{name: "out", good: len(out) >= columns, expected: columns, found: len(out)},
	); err != nil {
		return err
	}
	if rows < columns {
		return &RankDeficientError{}
	}
	g, rhs, err := gram(a, b, rows, columns)
	if err != nil {
		return err
	}
	w := columns + 1
	aug := make([]int64, columns*w)
	for i := 0; i < columns; i++ {
		copy(aug[i*w:i*w+columns], g[i*columns:(i+1)*columns])
		aug[i*w+columns] = rhs[i]
	}
	r, err := reduce(aug, columns, w)
	if err != nil {
		return err
	}
	if len(r.pivots) < columns || r.pivots[columns-1] >= columns {
		return &RankDeficientError{}
	}
	for i := 0; i < columns; i++ {
		out[i] = r.m[i*w+columns]
	}
	return nil
}

// ResidualExact writes the residual b - A x to out (rows entries) and returns
// its squared norm, exactly.
//
// Errors: *InvalidInputError for a negative dimension; *LengthError naming a,
// b, x or out; *OverflowError when a value does not fit in 128 bits.
func ResidualExact(a []int64, rows, columns int, b []int64, x, out []Ratio) (Ratio, error) {
	if err := shapeError(rows, columns); err != nil {
		return Ratio{}, err
	}
	c := &checked{function: "spaces"}
	size, ok := mulSize(rows, columns)
	if !ok {
		return Ratio{}, c.overflow()
	}
	if err := firstLength(
		lengthRule{name: "a", good: len(a) == size, expected: size, found: len(a)},
		lengthRule{name: "b", good: len(b) == rows, expected: rows, found: len(b)},
		lengthRule{name: "x", good: len(x) == columns, expected: columns, found: len(x)},
		lengthRule{name: "out", good: len(out) >= rows, expected: rows, found: len(out)},
	); err != nil {
		return Ratio{}, err
	}
	norm := new(big.Rat)
	for i := 0; i < rows; i++ {
		res := new(big.Rat).SetInt64(b[i])
		for j := 0; j < columns; j++ {
			res.Sub(res, new(big.Rat).Mul(new(big.Rat).SetInt64(a[i*columns+j]), toRat(x[j])))
		}
		fits(c, res)
		norm.Add(norm, new(big.Rat).Mul(res, res))
		fits(c, norm)
		setRatio(&out[i], res)
	}
	var n Ratio
	setRatio(&n, norm)
	return n, c.err()
}

// ProjectionMatrix writes the projection matrix A (A'A)^-1 A' onto the column
// space of a to out (rows by rows). a needs full column rank.
//
// Errors: as LeastSquaresExact, without b.
func ProjectionMatrix(a []int64, rows, columns int, out []Ratio) error {
	if err := spaceShape(a, rows, columns); err != nil {
		return err
	}
	if need := rows * rows; len(out) < need {
		return &LengthError{Name: "out", Expected: need, Found: len(out)}
	}
	if rows < columns {
		return &RankDeficientError{}
	}
	g, _, err := gram(a, nil, rows, columns)
	if err != nil {
		return err
	}
	inv := make([]Ratio, columns*columns)
	switch err := Inverse(g, columns, inv); {
	case err == nil:
	case isSingular(err):
		return &RankDeficientError{}
	default:
		return err
	}
	c := &checked{function: "spaces"}
	gi := make([]*big.Rat, len(inv))
	for i := range inv {
		gi[i] = toRat(inv[i])
	}
	t := make([]*big.Rat, rows*columns)
	for i := 0; i < rows; i++ {
		for k := 0; k < columns; k++ {
			acc := new(big.Rat)
			for s := 0; s < columns; s++ {
				acc.Add(acc, new(big.Rat).Mul(new(big.Rat).SetInt64(a[i*columns+s]), gi[s*columns+k]))
			}
			fits(c, acc)
			t[i*columns+k] = acc
		}
	}
	for i := 0; i < rows; i++ {
		for j := 0; j < rows; j++ {
			acc := new(big.Rat)
			for k := 0; k < columns; k++ {
				acc.Add(acc, new(big.Rat).Mul(t[i*columns+k], new(big.Rat).SetInt64(a[j*columns+k])))
			}
			fits(c, acc)
			setRatio(&out[i*rows+j], acc)
		}
	}
	return c.err()
}

func isSingular(err error) bool {
	var se *SingularError
	return errors.As(err, &se)
}
