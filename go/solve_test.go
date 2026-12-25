package linalgsmall

import (
	"errors"
	"io/fs"
	"math"
	"math/big"
	"os"
	"reflect"
	"regexp"
	"sort"
	"strings"
	"testing"
)

func TestSolveReplaysTheFixtures(t *testing.T) {
	replaySolve(t, Solve).finish(t, 21)
}

func TestAdjugateReplaysTheFixtures(t *testing.T) {
	replayAdjugate(t, Adjugate).finish(t, 41)
}

func nextEntry(state *uint64) int64 {
	*state = *state*6364136223846793005 + 1442695040888963407
	return int64((*state>>33)%17) - 8
}

// dotRow returns sum of a[i*n+k] * v[k*stride+col] over k.
func dotRow(a []int64, n, i int, v []big.Int, stride, col int) *big.Int {
	s := new(big.Int)
	for k := 0; k < n; k++ {
		s.Add(s, new(big.Int).Mul(big.NewInt(a[i*n+k]), &v[k*stride+col]))
	}
	return s
}

// checkAdjugate checks that a times adj is d times the identity and returns d.
func checkAdjugate(t *testing.T, a []int64, n int, adj []big.Int) *big.Int {
	t.Helper()
	var d *big.Int
	for i := 0; i < n; i++ {
		for j := 0; j < n; j++ {
			s := dotRow(a, n, i, adj, n, j)
			switch {
			case i != j && s.Sign() != 0:
				t.Fatalf("off-diagonal item %v for %v", s, a)
			case i == j && d == nil:
				d = s
			case i == j && d.Cmp(s) != 0:
				t.Fatalf("diagonal differs for %v", a)
			}
		}
	}
	return d
}

func TestSolvePropertiesForSizesUpToSeven(t *testing.T) {
	state := uint64(99)
	for n := 1; n <= 7; n++ {
		for range 60 {
			a, b := make([]int64, n*n), make([]int64, n)
			for i := range a {
				a[i] = nextEntry(&state)
			}
			for i := range b {
				b[i] = nextEntry(&state)
			}
			adj := make([]big.Int, n*n)
			if err := Adjugate(a, n, make([]big.Int, n*n), adj); err != nil {
				t.Fatal(err)
			}
			d := checkAdjugate(t, a, n, adj)
			out := make([]big.Int, n)
			den, err := Solve(a, n, b, make([]big.Int, n*(n+1)), out)
			if err != nil {
				if !errors.Is(err, ErrSingular) || d.Sign() != 0 {
					t.Fatalf("error %v with d %v", err, d)
				}
				continue
			}
			if den.Sign() <= 0 {
				t.Fatalf("denominator %v", den)
			}
			g := new(big.Int).Set(den)
			for i := 0; i < n; i++ {
				want := new(big.Int).Mul(big.NewInt(b[i]), den)
				if dotRow(a, n, i, out, 1, 0).Cmp(want) != 0 {
					t.Fatalf("A x != b for %v", a)
				}
				g = gcd(g, &out[i])
			}
			if g.Cmp(big.NewInt(1)) != 0 {
				t.Fatalf("common factor %v", g)
			}
		}
	}
}

func TestSolveAndAdjugateInputRules(t *testing.T) {
	w, o := make([]big.Int, 6), make([]big.Int, 2)
	named := func(err error, name string) bool {
		var le *LengthError
		return errors.As(err, &le) && le.Name == name
	}
	id := []int64{1, 0, 0, 1}
	if _, err := Solve([]int64{1, 2, 3}, 2, []int64{1, 1}, w, o); !named(err, "a") {
		t.Fatalf("a: %v", err)
	}
	if _, err := Solve(id, 2, []int64{1}, w, o); !named(err, "b") {
		t.Fatalf("b: %v", err)
	}
	if _, err := Solve(id, 2, []int64{1, 1}, w[:5], o); !named(err, "work") {
		t.Fatalf("work: %v", err)
	}
	if _, err := Solve(id, 2, []int64{1, 1}, w, o[:1]); !named(err, "out") {
		t.Fatalf("out: %v", err)
	}
	if d, err := Solve(nil, 0, nil, nil, nil); err != nil || d.Int64() != 1 {
		t.Fatalf("empty: %v %v", d, err)
	}
	adj := make([]big.Int, 4)
	if err := Adjugate([]int64{1, 2, 3}, 2, w, adj); !named(err, "a") {
		t.Fatalf("adjugate a: %v", err)
	}
	if err := Adjugate([]int64{1, 1, 1, 1}, 2, w[:3], adj); !named(err, "work") {
		t.Fatalf("adjugate work: %v", err)
	}
	if err := Adjugate([]int64{1, 1, 1, 1}, 2, w, adj[:3]); !named(err, "out") {
		t.Fatalf("adjugate out: %v", err)
	}
	if err := Adjugate(nil, 0, nil, nil); err != nil {
		t.Fatalf("adjugate empty: %v", err)
	}
	if _, err := Solve(nil, -1, nil, nil, nil); !errors.Is(err, ErrInvalidInput) {
		t.Fatalf("negative n: %v", err)
	}
}

func TestSolveAndAdjugateHugeValuesGiveAnErrorAndNoPanic(t *testing.T) {
	const m = math.MaxInt64
	huge := []int64{m, math.MinInt64, math.MinInt64, m, 1, 1, 1, 1, 1}
	mins := []int64{math.MinInt64, math.MinInt64, math.MinInt64}
	_, _ = Solve(huge, 3, mins, make([]big.Int, 12), make([]big.Int, 3))
	_ = Adjugate(huge, 3, make([]big.Int, 9), make([]big.Int, 9))
	wide := []int64{m, 1, 2, 3, 1, m - 1, 5, 7, 2, 3, m - 2, 11, 4, 6, 8, m - 3}
	_, err := Solve(wide, 4, []int64{1, 1, 1, 1}, make([]big.Int, 20), make([]big.Int, 4))
	if !errors.Is(err, ErrOverflow) {
		t.Fatalf("overflow: %v", err)
	}
	if _, err := Solve(nil, math.MaxInt, nil, nil, nil); !errors.Is(err, ErrOverflow) {
		t.Fatalf("size: %v", err)
	}
}

// goFunctions maps the name of each public Rust function to its Go function.
var goFunctions = map[string]any{
	"determinant":                Determinant,
	"rank":                       Rank,
	"rref":                       Rref,
	"characteristic_polynomial":  CharacteristicPolynomial,
	"solve":                      Solve,
	"adjugate":                   Adjugate,
	"inverse":                    Inverse,
	"inverse_with_determinant":   InverseWithDeterminant,
	"matrix_power":               MatrixPower,
	"trace":                      Trace,
	"transpose":                  Transpose,
	"multiply":                   Multiply,
	"identity":                   Identity,
	"is_symmetric":               IsSymmetric,
	"is_positive_definite_exact": IsPositiveDefiniteExact,
	"nullspace":                  Nullspace,
	"nullspace_integer":          NullspaceInteger,
	"column_space":               ColumnSpace,
	"row_space":                  RowSpace,
	"rank_nullity":               RankNullity,
	"solve_general":              SolveGeneral,
	"least_squares_exact":        LeastSquaresExact,
	"residual_exact":             ResidualExact,
	"projection_matrix":          ProjectionMatrix,
}

func TestEveryRustFunctionHasAGoFunction(t *testing.T) {
	re := regexp.MustCompile(`(?m)^pub fn (\w+)`)
	var found []string
	for _, file := range []string{"determinant", "echelon", "polynomial", "solve", "inverse", "spaces"} {
		data, err := fs.ReadFile(os.DirFS("../src"), file+".rs")
		if err != nil {
			t.Fatal(err)
		}
		text, _, _ := strings.Cut(string(data), "#[cfg(test)]")
		for _, m := range re.FindAllStringSubmatch(text, -1) {
			found = append(found, m[1])
		}
	}
	have := make([]string, 0, len(goFunctions))
	for name, fn := range goFunctions {
		if reflect.TypeOf(fn).Kind() != reflect.Func {
			t.Fatalf("%s is not a function", name)
		}
		have = append(have, name)
	}
	sort.Strings(found)
	sort.Strings(have)
	if !reflect.DeepEqual(found, have) {
		t.Fatalf("Rust functions %v, Go functions %v", found, have)
	}
}
