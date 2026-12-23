package linalgsmall

import (
	"errors"
	"fmt"
	"math/big"
	"strconv"
	"strings"
	"testing"

	"github.com/ricemath/ricemath-linalg-small/go/internal/fixture"
)

// fixtureFile is the shared table, as in tests/common/mod.rs.
const fixtureFile = "../tests/fixtures/values.tsv"

// row is one row of values.tsv.
type row struct {
	args  []string // the arguments
	err   string   // empty, or the kind of the error
	value string   // the expected value
	scale string   // the size for an error limit, or empty
}

// rows returns the rows of one function and fails when there is none. Every
// row has arguments, has an error or a value (not both), and a scale without ';'.
func rows(t *testing.T, function string) []row {
	t.Helper()
	table, err := fixture.Read(fixtureFile)
	if err != nil {
		t.Fatalf("read fixtures: %v", err)
	}
	var found []row
	for _, c := range table.Rows {
		if c[0] == function {
			found = append(found, row{args: strings.Split(c[1], ";"), err: c[2], value: c[3], scale: c[4]})
		}
	}
	if len(found) == 0 {
		t.Fatalf("no fixture rows for %s", function)
	}
	for _, r := range found {
		whole := len(r.args) > 0 && (r.err == "" || r.value == "")
		if !whole || strings.Contains(r.scale, ";") {
			t.Fatalf("bad fixture row for %s: %v", function, r)
		}
	}
	return found
}

// list returns the items of a list with commas, without empty items.
func list[T any](t *testing.T, text string, parse func(string) (T, error)) []T {
	t.Helper()
	var items []T
	for _, item := range strings.Split(text, ",") {
		if item == "" {
			continue
		}
		v, err := parse(item)
		if err != nil {
			t.Fatalf("bad list item %q: %v", item, err)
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

func parseRatio(s string) (Ratio, error) {
	n, d, _ := strings.Cut(s, "/")
	if d == "" {
		d = "1"
	}
	num, err := parseBig(n)
	if err != nil {
		return Ratio{}, err
	}
	den, err := parseBig(d)
	return Ratio{Numerator: num, Denominator: den}, err
}

func ratioEqual(a, b Ratio) bool {
	return a.Numerator.Cmp(b.Numerator) == 0 && a.Denominator.Cmp(b.Denominator) == 0
}

func bigsEqual(a, b []big.Int) bool {
	if len(a) != len(b) {
		return false
	}
	for i := range a {
		if a[i].Cmp(&b[i]) != 0 {
			return false
		}
	}
	return true
}

func bigInts(t *testing.T, text string) []big.Int {
	t.Helper()
	items := list(t, text, parseBig)
	out := make([]big.Int, 0, len(items))
	for _, z := range items {
		out = append(out, *z)
	}
	return out
}

func atoi(t *testing.T, s string) int {
	t.Helper()
	v, err := strconv.Atoi(s)
	if err != nil {
		t.Fatalf("bad integer %q: %v", s, err)
	}
	return v
}

// Report is the result of one replay.
type Report struct {
	Function  string
	Rows      int
	ErrorRows int
	Worst     float64 // the largest relative error of a value, 0 when all are exact
	Failures  []string
}

// failure returns "" or a message that starts with "failed rows".
func (r *Report) failure() string {
	if len(r.Failures) == 0 {
		return ""
	}
	return fmt.Sprintf("failed rows (%d of %d) in %s:\n%s", len(r.Failures), r.Rows, r.Function, strings.Join(r.Failures, "\n"))
}

// finish logs the report and reports every failure in one t.Errorf.
func (r *Report) finish(t *testing.T, minimum int) {
	t.Helper()
	t.Logf("%s: %d rows, %d error rows, worst error %g", r.Function, r.Rows, r.ErrorRows, r.Worst)
	if r.Rows < minimum {
		t.Errorf("failed rows: %s has %d rows, expected more than %d", r.Function, r.Rows, minimum-1)
	}
	if msg := r.failure(); msg != "" {
		t.Errorf("%s", msg)
	}
}

func (r *Report) fail(a any, format string, args ...any) {
	r.Failures = append(r.Failures, fmt.Sprintf("%v: %s", a, fmt.Sprintf(format, args...)))
}

// worse records the relative error of got against want.
func (r *Report) worse(got, want *big.Int) {
	diff := new(big.Float).SetInt(new(big.Int).Sub(got, want))
	scale := new(big.Float).SetInt(new(big.Int).Abs(want))
	if scale.Cmp(big.NewFloat(1)) < 0 {
		scale.SetInt64(1)
	}
	rel, _ := new(big.Float).Quo(diff.Abs(diff), scale).Float64()
	r.Worst = max(r.Worst, rel)
}

// kinds maps the error kind of a row to its sentinel.
var kinds = map[string]error{"overflow": ErrOverflow, "singular": ErrSingular, "length": ErrLength}

// checkKind checks the error kind of an error row, and the function name of an overflow.
func (r *Report) checkKind(a any, kind string, err error) {
	r.ErrorRows++
	want, known := kinds[kind]
	if !known || !errors.Is(err, want) {
		r.fail(a, "want %s error, got %v", kind, err)
		return
	}
	var over *OverflowError
	if errors.As(err, &over) && over.Function != r.Function {
		r.fail(a, "overflow names %q", over.Function)
	}
}

func (r *Report) checkBig(a any, got, want *big.Int) {
	if got.Cmp(want) != 0 {
		r.worse(got, want)
		if r.Worst == 0 {
			r.Worst = 1
		}
		r.fail(a, "got %v, want %v", got, want)
	}
}

func (r *Report) checkList(a any, got, want []big.Int) {
	if bigsEqual(got, want) {
		return
	}
	for i := range got {
		if i < len(want) {
			r.worse(&got[i], &want[i])
		}
	}
	r.fail(a, "got %v, want %v", got, want)
}

// replayDeterminant replays the rows of "determinant" with fn.
func replayDeterminant(t *testing.T, fn func([]int64, int, []big.Int) (*big.Int, error)) *Report {
	t.Helper()
	rep := &Report{Function: "determinant"}
	for _, r := range rows(t, rep.Function) {
		rep.Rows++
		n := atoi(t, r.args[0])
		a := list(t, r.args[1], parseInt64)
		got, err := fn(a, n, make([]big.Int, n*n))
		switch {
		case r.err != "":
			rep.checkKind(a, r.err, err)
		case err != nil:
			rep.fail(a, "unexpected error %v", err)
		default:
			want, _ := parseBig(r.value)
			rep.checkBig(a, got, want)
		}
	}
	return rep
}

// replayRank replays the rows of "rank" with fn.
func replayRank(t *testing.T, fn func([]int64, int, int, []big.Int) (int, error)) *Report {
	t.Helper()
	rep := &Report{Function: "rank"}
	for _, r := range rows(t, rep.Function) {
		rep.Rows++
		a := list(t, r.args[2], parseInt64)
		got, err := fn(a, atoi(t, r.args[0]), atoi(t, r.args[1]), make([]big.Int, len(a)))
		switch {
		case r.err != "":
			rep.checkKind(a, r.err, err)
		case err != nil:
			rep.fail(a, "unexpected error %v", err)
		case got != atoi(t, r.value):
			rep.fail(a, "got %d, want %s", got, r.value)
		}
	}
	return rep
}

// replayRref replays the rows of "rref" with fn; the returned count must be
// the rank from rankFn.
func replayRref(t *testing.T, fn func([]int64, int, int, []Ratio) (int, error), rankFn func([]int64, int, int, []big.Int) (int, error)) *Report {
	t.Helper()
	rep := &Report{Function: "rref"}
	for _, r := range rows(t, rep.Function) {
		rep.Rows++
		rs, cs := atoi(t, r.args[0]), atoi(t, r.args[1])
		a := list(t, r.args[2], parseInt64)
		out := make([]Ratio, len(a))
		for i := range out {
			out[i] = zeroRatio()
		}
		want := list(t, r.value, parseRatio)
		got, err := fn(a, rs, cs, out)
		wantRank, rankErr := rankFn(a, rs, cs, make([]big.Int, len(a)))
		switch {
		case r.err != "":
			rep.checkKind(a, r.err, err)
		case err != nil || rankErr != nil || got != wantRank:
			rep.fail(a, "rank %d (%v), want %d (%v)", got, err, wantRank, rankErr)
		case len(out) != len(want):
			rep.fail(a, "length %d, want %d", len(out), len(want))
		default:
			for i := range out {
				if !ratioEqual(out[i], want[i]) {
					rep.fail(a, "item %d is %v/%v, want %v/%v", i, out[i].Numerator, out[i].Denominator, want[i].Numerator, want[i].Denominator)
					break
				}
			}
		}
	}
	return rep
}

// replaySolve replays the rows of "solve" with fn; out starts as 7.
func replaySolve(t *testing.T, fn func([]int64, int, []int64, []big.Int, []big.Int) (*big.Int, error)) *Report {
	t.Helper()
	rep := &Report{Function: "solve"}
	for _, r := range rows(t, rep.Function) {
		rep.Rows++
		n := atoi(t, r.args[0])
		a, b := list(t, r.args[1], parseInt64), list(t, r.args[2], parseInt64)
		out := make([]big.Int, n)
		for i := range out {
			out[i].SetInt64(7)
		}
		got, err := fn(a, n, b, make([]big.Int, n*(n+1)), out)
		if r.err != "" {
			rep.checkKind(a, r.err, err)
			if r.err == "singular" && !bigsEqual(out, bigInts(t, strings.Repeat("7,", n))) {
				rep.fail(a, "out changed on a singular matrix")
			}
			continue
		}
		want := bigInts(t, r.value)
		if err != nil || len(want) == 0 {
			rep.fail(a, "unexpected error %v", err)
			continue
		}
		den := want[len(want)-1]
		rep.checkBig(a, got, &den)
		rep.checkList(a, out, want[:len(want)-1])
	}
	return rep
}

// replayAdjugate replays the rows of "adjugate" with fn.
func replayAdjugate(t *testing.T, fn func([]int64, int, []big.Int, []big.Int) error) *Report {
	t.Helper()
	rep := &Report{Function: "adjugate"}
	for _, r := range rows(t, rep.Function) {
		rep.Rows++
		n := atoi(t, r.args[0])
		a := list(t, r.args[1], parseInt64)
		out := make([]big.Int, n*n)
		err := fn(a, n, make([]big.Int, n*n), out)
		if err != nil {
			rep.fail(a, "unexpected error %v", err)
			continue
		}
		rep.checkList(a, out, bigInts(t, r.value))
	}
	return rep
}

// replayPolynomial replays the rows of "characteristic_polynomial" with fn.
func replayPolynomial(t *testing.T, fn func([]int64, int, []big.Int, []big.Int) error) *Report {
	t.Helper()
	rep := &Report{Function: "characteristic_polynomial"}
	for _, r := range rows(t, rep.Function) {
		rep.Rows++
		n := atoi(t, r.args[0])
		a := list(t, r.args[1], parseInt64)
		out := make([]big.Int, n+1)
		err := fn(a, n, make([]big.Int, 2*n*n), out)
		if err != nil {
			rep.fail(a, "unexpected error %v", err)
			continue
		}
		rep.checkList(a, out, bigInts(t, r.value))
	}
	return rep
}

func TestReplayRejectsAChangedValue(t *testing.T) {
	scaled := func(a []int64, n int, work []big.Int) (*big.Int, error) {
		d, err := Determinant(a, n, work)
		if err != nil {
			return nil, err
		}
		f := new(big.Float).Mul(new(big.Float).SetInt(d), big.NewFloat(1+1e-6))
		z, _ := f.Int(nil)
		if z.Cmp(d) == 0 {
			z.Add(z, big.NewInt(1))
		}
		return z, nil
	}
	rep := replayDeterminant(t, scaled)
	if !strings.HasPrefix(rep.failure(), "failed rows") || rep.Worst <= 0 {
		t.Fatalf("a changed value passed the replay: %q", rep.failure())
	}
}

func TestReplayHelperRules(t *testing.T) {
	if got := list(t, "1,,2", parseInt64); len(got) != 2 {
		t.Fatalf("list kept an empty item: %v", got)
	}
	if got := len(rows(t, "determinant")); got != 82 {
		t.Fatalf("determinant rows: %d", got)
	}
}
