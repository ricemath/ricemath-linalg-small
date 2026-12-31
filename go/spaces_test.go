package linalgsmall

import (
	"errors"
	"math/big"
	"strconv"
	"strings"
	"testing"

	"ricemath.com/linalg-small/internal/fixture"
)

// spaceRows returns the rows (args, value) of one function of spaces.tsv.
func spaceRows(t *testing.T, function string) [][3]string {
	t.Helper()
	table, err := fixture.Read("../tests/fixtures/spaces.tsv")
	if err != nil {
		t.Fatal(err)
	}
	var out [][3]string
	for _, c := range table.Rows {
		if c[0] == function {
			out = append(out, [3]string{c[1], c[2], c[3]})
		}
	}
	if len(out) < 2 {
		t.Fatalf("no rows for %s", function)
	}
	return out
}

func ints64(t *testing.T, text string) []int64 {
	t.Helper()
	var out []int64
	for _, s := range strings.Split(text, ",") {
		if s == "" {
			continue
		}
		v, err := strconv.ParseInt(s, 10, 64)
		if err != nil {
			t.Fatal(err)
		}
		out = append(out, v)
	}
	return out
}

func fracs(t *testing.T, text string) []string {
	t.Helper()
	var out []string
	for _, s := range strings.Split(text, ",") {
		if s != "" {
			out = append(out, s)
		}
	}
	return out
}

func text(r Ratio) string {
	if r.Denominator.Cmp(big.NewInt(1)) == 0 {
		return r.Numerator.String()
	}
	return r.Numerator.String() + "/" + r.Denominator.String()
}

func texts(rs []Ratio) []string {
	out := make([]string, len(rs))
	for i, r := range rs {
		out[i] = text(r)
	}
	return out
}

func sameList(t *testing.T, got, want []string, what string) {
	t.Helper()
	if strings.Join(got, ",") != strings.Join(want, ",") {
		t.Errorf("%s: got %v, want %v", what, got, want)
	}
}

func zeros(n int) []Ratio {
	out := make([]Ratio, n)
	for i := range out {
		out[i] = zeroRatio()
	}
	return out
}

func TestInverseReplaysTheFixtures(t *testing.T) {
	for _, r := range spaceRows(t, "inverse") {
		parts := strings.Split(r[0], ";")
		n, _ := strconv.Atoi(parts[0])
		a := ints64(t, parts[1])
		out := zeros(n * n)
		if r[1] == "Singular" {
			if err := Inverse(a, n, out); !errors.Is(err, ErrSingular) {
				t.Fatalf("%v: want singular, got %v", a, err)
			}
			continue
		}
		if err := Inverse(a, n, out); err != nil {
			t.Fatalf("%v: %v", a, err)
		}
		sameList(t, texts(out), fracs(t, r[2]), "inverse")
		withDet := zeros(n * n)
		det, err := InverseWithDeterminant(a, n, withDet)
		want, _ := Determinant(a, n, make([]big.Int, n*n))
		if err != nil || det.Cmp(want) != 0 {
			t.Errorf("determinant %v %v", det, err)
		}
	}
}

func TestRankNullityAndNullspaceReplayTheFixtures(t *testing.T) {
	rn := spaceRows(t, "rank_nullity")
	ns := spaceRows(t, "nullspace_integer")
	for i, r := range rn {
		parts := strings.Split(r[0], ";")
		rows, _ := strconv.Atoi(parts[0])
		cols, _ := strconv.Atoi(parts[1])
		a := ints64(t, parts[2])
		rank, nullity, err := RankNullity(a, rows, cols)
		if err != nil || strconv.Itoa(rank)+","+strconv.Itoa(nullity) != r[2] {
			t.Fatalf("rank_nullity %v: %d %d %v", a, rank, nullity, err)
		}
		out := make([]big.Int, cols*cols)
		count, err := NullspaceInteger(a, rows, cols, out)
		if err != nil || count != nullity {
			t.Fatalf("nullspace_integer %v: %d %v", a, count, err)
		}
		var got []string
		for k := 0; k < count*cols; k++ {
			got = append(got, out[k].String())
		}
		want := strings.NewReplacer("|", ",").Replace(ns[i][2])
		sameList(t, got, fracs(t, want), "nullspace_integer")
		rat := zeros(cols * cols)
		if c, err := Nullspace(a, rows, cols, rat); err != nil || c != count {
			t.Fatalf("nullspace %d %v", c, err)
		}
		for v := 0; v < count; v++ {
			for r := 0; r < rows; r++ {
				acc := new(big.Rat)
				for k := 0; k < cols; k++ {
					acc.Add(acc, new(big.Rat).Mul(new(big.Rat).SetInt64(a[r*cols+k]), toRat(rat[v*cols+k])))
				}
				if acc.Sign() != 0 {
					t.Fatalf("A v is not 0 for %v", a)
				}
			}
		}
		basis := make([]int64, rows*cols)
		if c, err := ColumnSpace(a, rows, cols, basis); err != nil || c != rank {
			t.Fatalf("column space %d %v", c, err)
		}
		if c, err := RowSpace(a, rows, cols, zeros(rows*cols)); err != nil || c != rank {
			t.Fatalf("row space %d %v", c, err)
		}
	}
}

func TestLeastSquaresReplaysTheFixtures(t *testing.T) {
	for _, r := range spaceRows(t, "least_squares") {
		parts := strings.Split(r[0], ";")
		rows, _ := strconv.Atoi(parts[0])
		cols, _ := strconv.Atoi(parts[1])
		a, b := ints64(t, parts[2]), ints64(t, parts[3])
		x := zeros(cols)
		err := LeastSquaresExact(a, rows, cols, b, x)
		if r[1] == "RankDeficient" {
			if !errors.Is(err, ErrRankDeficient) {
				t.Fatalf("want rank deficient, got %v", err)
			}
			continue
		}
		if err != nil {
			t.Fatal(err)
		}
		want := strings.Split(r[2], "|")
		sameList(t, texts(x), fracs(t, want[0]), "x")
		res := zeros(rows)
		norm, err := ResidualExact(a, rows, cols, b, x, res)
		if err != nil {
			t.Fatal(err)
		}
		sameList(t, texts(res), fracs(t, want[1]), "residual")
		if text(norm) != want[2] {
			t.Errorf("norm %s, want %s", text(norm), want[2])
		}
	}
}

func TestPositiveDefiniteReplaysTheFixtures(t *testing.T) {
	for _, r := range spaceRows(t, "positive_definite") {
		parts := strings.Split(r[0], ";")
		n, _ := strconv.Atoi(parts[0])
		got, err := IsPositiveDefiniteExact(ints64(t, parts[1]), n)
		if err != nil || got != (r[2] == "true") {
			t.Errorf("%v: %v %v", parts, got, err)
		}
	}
}

func TestHandValues(t *testing.T) {
	out := zeros(4)
	if err := MatrixPower([]int64{1, 1, 1, 0}, 2, 10, out); err != nil || text(out[0]) != "89" {
		t.Errorf("power %v %v", texts(out), err)
	}
	if err := MatrixPower([]int64{1, 2, 3, 4}, 2, -1, out); err != nil || text(out[2]) != "3/2" {
		t.Errorf("negative power %v %v", texts(out), err)
	}
	if tr, _ := Trace([]int64{1, 2, 3, 4}, 2); tr.Int64() != 5 {
		t.Errorf("trace %v", tr)
	}
	tr := make([]int64, 6)
	if err := Transpose([]int64{1, 2, 3, 4, 5, 6}, 2, 3, tr); err != nil || tr[1] != 4 {
		t.Errorf("transpose %v", tr)
	}
	prod := make([]big.Int, 4)
	if err := Multiply([]int64{1, 2, 3, 4}, []int64{5, 6, 7, 8}, 2, 2, 2, prod); err != nil || prod[3].Int64() != 50 {
		t.Errorf("multiply %v", prod)
	}
	id := make([]int64, 4)
	if err := Identity(2, id); err != nil || id[0] != 1 || id[1] != 0 {
		t.Errorf("identity %v", id)
	}
	if ok, _ := IsSymmetric([]int64{1, 2, 2, 1}, 2); !ok {
		t.Error("symmetric")
	}
}

func TestHandValuesSolve(t *testing.T) {
	p, basis := zeros(3), zeros(6)
	sol, err := SolveGeneral([]int64{1, 2, 3, 2, 4, 6}, 2, 3, []int64{6, 12}, p, basis)
	if err != nil || !sol.Consistent || sol.Nullity != 2 || text(p[0]) != "6" {
		t.Errorf("solve general %v %v", sol, err)
	}
	sol, err = SolveGeneral([]int64{1, 2, 3, 2, 4, 6}, 2, 3, []int64{6, 13}, p, basis)
	if err != nil || sol.Consistent {
		t.Errorf("inconsistent %v %v", sol, err)
	}
	proj := zeros(4)
	if err := ProjectionMatrix([]int64{1, 1}, 2, 1, proj); err != nil || text(proj[0]) != "1/2" {
		t.Errorf("projection %v %v", texts(proj), err)
	}
}

func TestInvalidInputs(t *testing.T) {
	out := zeros(4)
	if err := Inverse(nil, 0, out); !errors.Is(err, ErrInvalidInput) {
		t.Errorf("empty: %v", err)
	}
	if err := Inverse([]int64{1, 2, 3}, 2, out); !errors.Is(err, ErrLength) {
		t.Errorf("length: %v", err)
	}
	if err := Inverse([]int64{1, 2, 2, 4}, 2, out); !errors.Is(err, ErrSingular) {
		t.Errorf("singular: %v", err)
	}
	if _, err := Nullspace(nil, 0, 2, out); !errors.Is(err, ErrInvalidInput) {
		t.Errorf("nullspace empty: %v", err)
	}
	if err := LeastSquaresExact([]int64{1, 1, 2, 2}, 2, 2, []int64{1, 2}, out); !errors.Is(err, ErrRankDeficient) {
		t.Errorf("rank deficient: %v", err)
	}
	if err := ProjectionMatrix([]int64{1, 1, 2, 2}, 2, 2, zeros(4)); !errors.Is(err, ErrRankDeficient) {
		t.Errorf("projection rank deficient: %v", err)
	}
}
