package linalgsmall

import (
	"errors"
	"math"
	"math/big"
	"testing"
)

func TestRankReplaysTheFixtures(t *testing.T) {
	replayRank(t, Rank).finish(t, 91)
}

func TestRrefReplaysTheFixtures(t *testing.T) {
	replayRref(t, Rref, Rank).finish(t, 91)
}

func ratioOfInt(v int64) Ratio {
	return Ratio{Numerator: big.NewInt(v), Denominator: big.NewInt(1)}
}

func ratios(n int, v int64) []Ratio {
	out := make([]Ratio, n)
	for i := range out {
		out[i] = ratioOfInt(v)
	}
	return out
}

// checkForm checks pivot order, pivot columns, zero rows and canonical fractions.
func checkForm(t *testing.T, out []Ratio, rows, columns, wantRank int) {
	t.Helper()
	previous, zeroSeen, found := -1, false, 0
	for r := 0; r < rows; r++ {
		row := out[r*columns : (r+1)*columns]
		pivot := -1
		for c, x := range row {
			if x.Denominator.Sign() <= 0 || gcd(x.Numerator, x.Denominator).Cmp(big.NewInt(1)) != 0 {
				t.Fatalf("not canonical: %v/%v", x.Numerator, x.Denominator)
			}
			if pivot < 0 && x.Numerator.Sign() != 0 {
				pivot = c
			}
		}
		if pivot < 0 {
			zeroSeen = true
			continue
		}
		if zeroSeen || pivot <= previous || !ratioEqual(row[pivot], ratioOfInt(1)) {
			t.Fatalf("bad pivot in row %d", r)
		}
		for other := 0; other < rows; other++ {
			if other != r && out[other*columns+pivot].Numerator.Sign() != 0 {
				t.Fatalf("pivot column %d is not clear", pivot)
			}
		}
		previous = pivot
		found++
	}
	if found != wantRank {
		t.Fatalf("found %d pivots, want %d", found, wantRank)
	}
}

// scaleToIntegers scales each rational row to integers; this keeps its row space.
func scaleToIntegers(t *testing.T, out []Ratio, columns int) []int64 {
	t.Helper()
	var integers []int64
	for r := 0; r < len(out); r += columns {
		d := big.NewInt(1)
		for _, x := range out[r : r+columns] {
			g := gcd(d, x.Denominator)
			d = new(big.Int).Mul(new(big.Int).Quo(d, g), x.Denominator)
		}
		for _, x := range out[r : r+columns] {
			v := new(big.Int).Mul(x.Numerator, new(big.Int).Quo(d, x.Denominator))
			if !v.IsInt64() {
				t.Fatalf("scaled value %v is too large", v)
			}
			integers = append(integers, v.Int64())
		}
	}
	return integers
}

func TestRectangularPropertiesAndIdempotence(t *testing.T) {
	state := uint64(17)
	for rows := 1; rows <= 8; rows++ {
		for columns := 1; columns <= 9; columns++ {
			for sample := range 12 {
				a := make([]int64, rows*columns)
				for i := range a {
					state = state*6364136223846793005 + 1
					a[i] = int64((state>>32)%7) - 3
				}
				if sample%3 == 0 {
					clear(a[:columns])
				}
				if sample%3 == 1 && rows > 1 {
					copy(a[(rows-1)*columns:], a[:columns])
				}
				out := ratios(len(a), 0)
				r, err := Rref(a, rows, columns, out)
				if err != nil {
					t.Fatal(err)
				}
				if rk, err := Rank(a, rows, columns, make([]big.Int, len(a))); err != nil || rk != r {
					t.Fatalf("rank %d %v, rref %d", rk, err, r)
				}
				checkForm(t, out, rows, columns, r)
				twice := ratios(len(a), 0)
				if r2, err := Rref(scaleToIntegers(t, out, columns), rows, columns, twice); err != nil || r2 != r {
					t.Fatalf("second rref: %d %v", r2, err)
				}
				for i := range out {
					if !ratioEqual(out[i], twice[i]) {
						t.Fatalf("rref is not idempotent for %v", a)
					}
				}
				for i, j := 0, len(a)-1; i < j; i, j = i+1, j-1 {
					a[i], a[j] = a[j], a[i]
				}
				if rk, err := Rank(a, rows, columns, make([]big.Int, len(a))); err != nil || rk != r {
					t.Fatalf("reversed rank %d %v, want %d", rk, err, r)
				}
			}
		}
	}
}

func lengthIs(err error, name string, expected, found int) bool {
	var le *LengthError
	return errors.As(err, &le) && *le == LengthError{Name: name, Expected: expected, Found: found}
}

func overflowIs(err error, function string) bool {
	var oe *OverflowError
	return errors.As(err, &oe) && oe.Function == function
}

func TestRankAndRrefInputRulesAndEmptyShapes(t *testing.T) {
	ones := func(n int) []int64 {
		s := make([]int64, n)
		for i := range s {
			s[i] = 1
		}
		return s
	}
	work := make([]big.Int, 6)
	out := ratios(7, 7)
	if _, err := Rank(ones(5), 2, 3, work); !lengthIs(err, "a", 6, 5) {
		t.Fatalf("rank a: %v", err)
	}
	if _, err := Rank(ones(6), 2, 3, work[:5]); !lengthIs(err, "work", 6, 5) {
		t.Fatalf("rank work: %v", err)
	}
	if _, err := Rref(ones(7), 2, 3, out); !lengthIs(err, "a", 6, 7) {
		t.Fatalf("rref a: %v", err)
	}
	if _, err := Rref(ones(6), 2, 3, out[:5]); !lengthIs(err, "out", 6, 5) {
		t.Fatalf("rref out: %v", err)
	}
	for _, x := range out {
		if !ratioEqual(x, ratioOfInt(7)) {
			t.Fatal("out changed after a length error")
		}
	}
	for _, s := range [][2]int{{0, 0}, {0, 3}, {4, 0}, {math.MaxInt, 0}, {0, math.MaxInt}} {
		if r, err := Rank(nil, s[0], s[1], nil); r != 0 || err != nil {
			t.Fatalf("rank %v: %d %v", s, r, err)
		}
		if r, err := Rref(nil, s[0], s[1], nil); r != 0 || err != nil {
			t.Fatalf("rref %v: %d %v", s, r, err)
		}
	}
	if _, err := Rank(nil, math.MaxInt, 2, nil); !overflowIs(err, "rank") {
		t.Fatalf("rank shape: %v", err)
	}
	if _, err := Rref(nil, math.MaxInt, 2, nil); !overflowIs(err, "rref") {
		t.Fatalf("rref shape: %v", err)
	}
	if _, err := Rank(nil, -1, 2, nil); !errors.Is(err, ErrInvalidInput) {
		t.Fatalf("negative rows: %v", err)
	}
	twos := []int64{2, 2, 2, 2, 2, 2}
	if r, err := Rref(twos, 2, 3, out); r != 1 || err != nil {
		t.Fatalf("rref twos: %d %v", r, err)
	}
	if !ratioEqual(out[6], ratioOfInt(7)) {
		t.Fatal("an extra output item changed")
	}
}

func TestRankAndRrefExtremeValuesReturnErrorsWithoutPanics(t *testing.T) {
	out := ratios(16, 0)
	for n := 1; n <= 4; n++ {
		a := make([]int64, n*n)
		for i := range a {
			a[i] = math.MaxInt64
			if i%3 == 0 {
				a[i] = math.MinInt64
			}
		}
		_, _ = Rank(a, n, n, make([]big.Int, 16))
		_, _ = Rref(a, n, n, out)
	}
	const m = math.MaxInt64
	a := []int64{m, 1, 2, 3, 1, m - 1, 5, 7, 2, 3, m - 2, 11, 4, 6, 8, m - 3}
	if _, err := Rank(a, 4, 4, make([]big.Int, 16)); !overflowIs(err, "rank") {
		t.Fatalf("rank: %v", err)
	}
	if _, err := Rref(a, 4, 4, out); !overflowIs(err, "rref") {
		t.Fatalf("rref: %v", err)
	}
	if r, err := Rref([]int64{math.MinInt64, math.MaxInt64}, 1, 2, out); r != 1 || err != nil {
		t.Fatalf("min/max: %d %v", r, err)
	}
	want := Ratio{Numerator: big.NewInt(-math.MaxInt64), Denominator: new(big.Int).Neg(big.NewInt(math.MinInt64))}
	if !ratioEqual(out[1], want) {
		t.Fatalf("out[1] = %v/%v", out[1].Numerator, out[1].Denominator)
	}
}
