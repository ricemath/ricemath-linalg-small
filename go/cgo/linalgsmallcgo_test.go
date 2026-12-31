//go:build cgo

package linalgsmallcgo

import (
	"errors"
	"fmt"
	"math/big"
	"os"
	"slices"
	"strconv"
	"strings"
	"sync"
	"testing"

	linalgsmall "ricemath.com/linalg-small"
	"ricemath.com/linalg-small/internal/fixture"
)

// fixtureFile is the shared table, as in the replay helper of package linalgsmall.
const fixtureFile = "../../tests/fixtures/values.tsv"

// row is one row of values.tsv.
type row struct {
	args       []string
	err, value string
}

// functions lists the wrapped functions with their fixture names.
var functions = []string{"determinant", "solve", "adjugate", "rank", "rref", "characteristic_polynomial"}

// rows returns the rows of one function and fails when there is none.
func rows(tb testing.TB, function string) []row {
	tb.Helper()
	table, err := fixture.Read(fixtureFile)
	if err != nil {
		tb.Fatalf("read fixtures: %v", err)
	}
	var found []row
	for _, c := range table.Rows {
		if c[0] == function {
			found = append(found, row{args: strings.Split(c[1], ";"), err: c[2], value: c[3]})
		}
	}
	if len(found) == 0 {
		tb.Fatalf("no fixture rows for %s", function)
	}
	return found
}

// list parses the items of a list with commas, without empty items.
func list[T any](tb testing.TB, text string, parse func(string) (T, error)) []T {
	tb.Helper()
	var items []T
	for _, item := range strings.Split(text, ",") {
		if item == "" {
			continue
		}
		v, err := parse(item)
		if err != nil {
			tb.Fatalf("bad list item %q: %v", item, err)
		}
		items = append(items, v)
	}
	return items
}

func parseInt64(s string) (int64, error) { return strconv.ParseInt(s, 10, 64) }

func parseBig(s string) (*big.Int, error) {
	z, ok := new(big.Int).SetString(s, 10)
	if !ok {
		return nil, fmt.Errorf("not an integer: %q", s)
	}
	return z, nil
}

func atoi(tb testing.TB, s string) int {
	tb.Helper()
	v, err := strconv.Atoi(s)
	if err != nil {
		tb.Fatalf("bad integer %q: %v", s, err)
	}
	return v
}

// ratioText writes a fraction as numerator/denominator.
func ratioText(n, d *big.Int) string { return n.String() + "/" + d.String() }

// canon writes a fixture value in the form of the results of an api.
func canon(tb testing.TB, function, value string) string {
	tb.Helper()
	var items []string
	for _, item := range list(tb, value, func(s string) (string, error) { return s, nil }) {
		n, d, _ := strings.Cut(item, "/")
		if d == "" {
			d = "1"
		}
		num, err := parseBig(n)
		if err != nil {
			tb.Fatal(err)
		}
		den, err := parseBig(d)
		if err != nil {
			tb.Fatal(err)
		}
		if function == "rref" {
			items = append(items, ratioText(num, den))
		} else {
			items = append(items, num.String())
		}
	}
	return strings.Join(items, ",")
}

func bigsText(v []big.Int) string {
	items := make([]string, len(v))
	for i := range v {
		items[i] = v[i].String()
	}
	return strings.Join(items, ",")
}

// api holds the six functions of one package.
type api struct {
	determinant func([]int64, int, []big.Int) (*big.Int, error)
	solve       func([]int64, int, []int64, []big.Int, []big.Int) (*big.Int, error)
	adjugate    func([]int64, int, []big.Int, []big.Int) error
	rank        func([]int64, int, int, []big.Int) (int, error)
	rref        func([]int64, int, int, []linalgsmall.Ratio) (int, error)
	polynomial  func([]int64, int, []big.Int, []big.Int) error
}

var (
	pureAPI = api{linalgsmall.Determinant, linalgsmall.Solve, linalgsmall.Adjugate, linalgsmall.Rank, linalgsmall.Rref, linalgsmall.CharacteristicPolynomial}
	cgoAPI  = api{Determinant, Solve, Adjugate, Rank, Rref, CharacteristicPolynomial}
)

// run calls one function with the arguments of a fixture row and writes the
// result as text, in the form of canon.
func (p api) run(tb testing.TB, function string, args []string) (string, error) {
	tb.Helper()
	switch function {
	case "determinant":
		n := atoi(tb, args[0])
		d, err := p.determinant(list(tb, args[1], parseInt64), n, make([]big.Int, n*n))
		if err != nil {
			return "", err
		}
		return d.String(), nil
	case "solve":
		n := atoi(tb, args[0])
		out := make([]big.Int, n)
		d, err := p.solve(list(tb, args[1], parseInt64), n, list(tb, args[2], parseInt64), make([]big.Int, n*(n+1)), out)
		if err != nil {
			return "", err
		}
		return bigsText(out) + "," + d.String(), nil
	case "adjugate":
		n := atoi(tb, args[0])
		out := make([]big.Int, n*n)
		err := p.adjugate(list(tb, args[1], parseInt64), n, make([]big.Int, n*n), out)
		return bigsText(out), err
	case "rank":
		a := list(tb, args[2], parseInt64)
		r, err := p.rank(a, atoi(tb, args[0]), atoi(tb, args[1]), make([]big.Int, len(a)))
		return strconv.Itoa(r), err
	case "rref":
		a := list(tb, args[2], parseInt64)
		out := make([]linalgsmall.Ratio, len(a))
		if _, err := p.rref(a, atoi(tb, args[0]), atoi(tb, args[1]), out); err != nil {
			return "", err
		}
		items := make([]string, len(out))
		for i, r := range out {
			items[i] = ratioText(r.Numerator, r.Denominator)
		}
		return strings.Join(items, ","), nil
	default:
		n := atoi(tb, args[0])
		out := make([]big.Int, n+1)
		err := p.polynomial(list(tb, args[1], parseInt64), n, make([]big.Int, 2*n*n), out)
		return bigsText(out), err
	}
}

// sentinels are the error kinds of package linalgsmall.
var sentinels = []error{linalgsmall.ErrInvalidInput, linalgsmall.ErrLength, linalgsmall.ErrOverflow, linalgsmall.ErrSingular, linalgsmall.ErrWrite}

// sameKind reports whether two errors have the same kind.
func sameKind(a, b error) bool {
	for _, s := range sentinels {
		if errors.Is(a, s) != errors.Is(b, s) {
			return false
		}
	}
	return true
}

var kinds = map[string]error{"overflow": linalgsmall.ErrOverflow, "singular": linalgsmall.ErrSingular, "length": linalgsmall.ErrLength}

func TestAgreementOnFixtureRows(t *testing.T) {
	for _, function := range functions {
		t.Run(function, func(t *testing.T) {
			total, equal := 0, 0
			for _, r := range rows(t, function) {
				total++
				want, wantErr := pureAPI.run(t, function, r.args)
				got, gotErr := cgoAPI.run(t, function, r.args)
				if (wantErr == nil) != (gotErr == nil) || !sameKind(wantErr, gotErr) {
					t.Errorf("%v: pure %v, cgo %v", r.args, wantErr, gotErr)
					continue
				}
				if r.err != "" {
					if kind, known := kinds[r.err]; !known || !errors.Is(gotErr, kind) {
						t.Errorf("%v: want %s error, got %v", r.args, r.err, gotErr)
					}
					var pe, ce *linalgsmall.OverflowError
					if errors.As(wantErr, &pe) && (!errors.As(gotErr, &ce) || ce.Function != pe.Function) {
						t.Errorf("%v: overflow names differ: %v and %v", r.args, wantErr, gotErr)
					}
					equal++
					continue
				}
				if gotErr != nil {
					t.Errorf("%v: unexpected error %v", r.args, gotErr)
					continue
				}
				if row := canon(t, function, r.value); got != row {
					t.Errorf("%v: cgo %s, fixture %s", r.args, got, row)
				}
				// The values are exact integers: the tolerance is 0, so twice it is 0.
				if got == want {
					equal++
				} else {
					t.Errorf("%v: cgo %s, pure %s", r.args, got, want)
				}
			}
			t.Logf("%s: %d rows, %d with equal bits", function, total, equal)
		})
	}
}

func TestInvalidInputsHaveTheSameErrorAsPureGo(t *testing.T) {
	big1 := make([]big.Int, 4)
	cases := map[string]func(a api) error{
		"n determinant": func(a api) error { _, err := a.determinant(nil, -1, nil); return err },
		"n solve":       func(a api) error { _, err := a.solve(nil, -1, nil, nil, nil); return err },
		"n adjugate":    func(a api) error { return a.adjugate(nil, -2, nil, nil) },
		"rows":          func(a api) error { _, err := a.rank(nil, -1, 2, nil); return err },
		"columns":       func(a api) error { _, err := a.rref(nil, 2, -1, nil); return err },
		"n polynomial":  func(a api) error { return a.polynomial(nil, -3, nil, nil) },
	}
	for name, call := range cases {
		var pe, ce *linalgsmall.InvalidInputError
		perr, cerr := call(pureAPI), call(cgoAPI)
		if !errors.As(perr, &pe) || !errors.As(cerr, &ce) || pe.Name != ce.Name {
			t.Errorf("%s: pure %v, cgo %v", name, perr, cerr)
		}
	}
	lengthCases := map[string]func(a api) error{
		"a":    func(a api) error { _, err := a.determinant([]int64{1}, 2, big1); return err },
		"work": func(a api) error { _, err := a.determinant([]int64{1, 2, 3, 4}, 2, big1[:3]); return err },
		"b":    func(a api) error { _, err := a.solve([]int64{1}, 1, nil, big1, big1); return err },
		"out":  func(a api) error { return a.adjugate([]int64{1, 2, 3, 4}, 2, big1, big1[:3]) },
	}
	for name, call := range lengthCases {
		var pe, ce *linalgsmall.LengthError
		perr, cerr := call(pureAPI), call(cgoAPI)
		if !errors.As(perr, &pe) || !errors.As(cerr, &ce) || *pe != *ce || pe.Name != name {
			t.Errorf("%s: pure %v, cgo %v", name, perr, cerr)
		}
	}
}

func TestConcurrentCallsKeepTheirOwnResult(t *testing.T) {
	var wg sync.WaitGroup
	for g := range 8 {
		wg.Add(1)
		go func() {
			defer wg.Done()
			for range 200 {
				switch g % 4 {
				case 0: // a valid determinant of its own value
					d, err := Determinant([]int64{int64(g + 2)}, 1, make([]big.Int, 1))
					if err != nil || d.Int64() != int64(g+2) {
						t.Errorf("goroutine %d: determinant %v, %v", g, d, err)
					}
				case 1: // a singular system
					_, err := Solve([]int64{0}, 1, []int64{1}, make([]big.Int, 2), make([]big.Int, 1))
					if !errors.Is(err, linalgsmall.ErrSingular) {
						t.Errorf("goroutine %d: solve %v", g, err)
					}
				case 2: // a valid rank of its own size
					a := make([]int64, g+1)
					a[0] = 1
					r, err := Rank(a, 1, g+1, make([]big.Int, g+1))
					if err != nil || r != 1 {
						t.Errorf("goroutine %d: rank %d, %v", g, r, err)
					}
				default: // a wrong length with its own size
					_, err := Rank(make([]int64, g), 2, 2, make([]big.Int, 4))
					var le *linalgsmall.LengthError
					if !errors.As(err, &le) || le.Name != "a" || le.Found != g {
						t.Errorf("goroutine %d: rank %v", g, err)
					}
				}
			}
		}()
	}
	wg.Wait()
}

// firstGood returns the arguments of the first row of a function with a value.
func firstGood(tb testing.TB, function string) []string {
	tb.Helper()
	for _, r := range rows(tb, function) {
		if r.err == "" {
			return r.args
		}
	}
	tb.Fatalf("no good row for %s", function)
	return nil
}

func benchDeterminant(b *testing.B, f func([]int64, int, []big.Int) (*big.Int, error)) {
	args := firstGood(b, "determinant")
	n := atoi(b, args[0])
	a, work := list(b, args[1], parseInt64), make([]big.Int, n*n)
	b.ResetTimer()
	for range b.N {
		if _, err := f(a, n, work); err != nil {
			b.Fatal(err)
		}
	}
}

func benchRank(b *testing.B, f func([]int64, int, int, []big.Int) (int, error)) {
	args := firstGood(b, "rank")
	a := list(b, args[2], parseInt64)
	rs, cs, work := atoi(b, args[0]), atoi(b, args[1]), make([]big.Int, len(a))
	b.ResetTimer()
	for range b.N {
		if _, err := f(a, rs, cs, work); err != nil {
			b.Fatal(err)
		}
	}
}

func BenchmarkDeterminantGo(b *testing.B)  { benchDeterminant(b, linalgsmall.Determinant) }
func BenchmarkDeterminantCgo(b *testing.B) { benchDeterminant(b, Determinant) }
func BenchmarkRankGo(b *testing.B)         { benchRank(b, linalgsmall.Rank) }
func BenchmarkRankCgo(b *testing.B)        { benchRank(b, Rank) }

// freshFile is the generated table of oracle points that are not fixtures.
const freshFile = "../../tests/sverif/generated/fresh_points.tsv"

// freshArgs builds the argument list of a fixture row from a fresh point.
func freshArgs(function string, c []string) []string {
	switch function {
	case "solve":
		return []string{c[1], c[3], c[4]}
	case "rank", "rref":
		return []string{c[1], c[2], c[3]}
	default:
		return []string{c[1], c[3]}
	}
}

// TestFreshAgreement checks one generated fresh point set per function: pure Go and cgo
// agree on results and errors, and both agree with the exact oracle (no rounding).
func TestFreshAgreement(t *testing.T) {
	data, err := os.ReadFile(freshFile)
	if err != nil {
		t.Fatal(err)
	}
	counts := map[string]int{}
	for _, line := range strings.Split(string(data), "\n")[2:] {
		c := strings.Split(line, "\t")
		if len(c) < 7 || !slices.Contains(functions, c[0]) {
			continue
		}
		function, args := c[0], freshArgs(c[0], c)
		counts[function]++
		want, wantErr := pureAPI.run(t, function, args)
		got, gotErr := cgoAPI.run(t, function, args)
		if c[5] != "" {
			if kind, known := kinds[c[5]]; !known || !errors.Is(gotErr, kind) || !sameKind(wantErr, gotErr) {
				t.Errorf("%s %v: want %s error, pure %v, cgo %v", function, args, c[5], wantErr, gotErr)
			}
			continue
		}
		oracle := canon(t, function, c[6])
		// The documented limit: an early Overflow is allowed on either side, a wrong value never.
		for _, side := range []struct {
			name, value string
			err         error
		}{{"pure", want, wantErr}, {"cgo", got, gotErr}} {
			switch {
			case side.err == nil && side.value != oracle:
				t.Errorf("%s %v: %s %s, oracle %s", function, args, side.name, side.value, oracle)
			case side.err != nil && !errors.Is(side.err, linalgsmall.ErrOverflow):
				t.Errorf("%s %v: %s unexpected error %v", function, args, side.name, side.err)
			}
		}
	}
	for _, function := range functions {
		if counts[function] == 0 {
			t.Errorf("no fresh points for %s", function)
		}
	}
}
