package linalgsmall

import (
	"errors"
	"fmt"
	"math"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"github.com/ricemath/ricemath-linalg-small/go/internal/fixture"
)

func TestModule(t *testing.T) {
	data, err := os.ReadFile("go.mod")
	if err != nil {
		t.Fatal(err)
	}
	want := "module github.com/ricemath/ricemath-linalg-small/go\n\ngo 1.24"
	if strings.TrimSpace(string(data)) != want {
		t.Fatalf("go.mod = %q", data)
	}
	if _, err := os.Stat("go.sum"); !errors.Is(err, os.ErrNotExist) {
		t.Fatalf("go.sum must be absent: %v", err)
	}
}

func TestVersion(t *testing.T) {
	data, err := os.ReadFile("../Cargo.toml")
	if err != nil {
		t.Fatal(err)
	}
	for line := range strings.SplitSeq(string(data), "\n") {
		if strings.HasPrefix(line, "version = ") {
			if got := strings.Trim(strings.TrimPrefix(line, "version = "), "\""); got != Version {
				t.Fatalf("Go version %q, Cargo version %q", Version, got)
			}
			return
		}
	}
	t.Fatal("Cargo version is absent")
}

func TestErrors(t *testing.T) {
	cases := []struct {
		err  error
		text string
		as   func(error) bool
	}{
		{&InvalidInputError{Name: "n", Reason: "must be positive"}, "n: must be positive", func(err error) bool {
			var target *InvalidInputError
			return errors.As(err, &target) && target.Name == "n" && target.Reason == "must be positive"
		}},
		{&LengthError{Name: "a", Expected: 4, Found: 3}, "a: length 3, expected 4", func(err error) bool {
			var target *LengthError
			return errors.As(err, &target) && target.Name == "a" && target.Expected == 4 && target.Found == 3
		}},
		{&OverflowError{Function: "determinant"}, "determinant: the value does not fit", func(err error) bool {
			var target *OverflowError
			return errors.As(err, &target) && target.Function == "determinant"
		}},
		{&SingularError{}, "a: the matrix is singular", func(err error) bool {
			var target *SingularError
			return errors.As(err, &target)
		}},
		{&WriteError{}, "the writer reported an error", func(err error) bool {
			var target *WriteError
			return errors.As(err, &target)
		}},
	}
	sentinels := []error{ErrInvalidInput, ErrLength, ErrOverflow, ErrSingular, ErrWrite, errors.New("unrelated")}
	for caseIndex, tc := range cases {
		t.Run(tc.text, func(t *testing.T) {
			if got := tc.err.Error(); got != tc.text {
				t.Fatalf("Error() = %q", got)
			}
			wrapped := fmt.Errorf("wrapped: %w", tc.err)
			for sentinelIndex, sentinel := range sentinels {
				if got := errors.Is(wrapped, sentinel); got != (sentinelIndex == caseIndex) {
					t.Errorf("Is(%v) = %v", sentinel, got)
				}
			}
			if errors.Is(wrapped, nil) {
				t.Error("Is(nil) = true")
			}
			if !tc.as(wrapped) {
				t.Error("As did not preserve the error fields")
			}
		})
	}
}

func TestFixtureRead(t *testing.T) {
	table, err := fixture.Read("../tests/fixtures/values.tsv")
	if err != nil {
		t.Fatal(err)
	}
	if len(table.Rows) != 501 {
		t.Fatalf("rows = %d, want 501", len(table.Rows))
	}
	columns := []string{"function", "args", "error", "value", "scale"}
	if len(table.Columns) != len(columns) {
		t.Fatalf("columns = %v", table.Columns)
	}
	for i, name := range columns {
		if table.Columns[i] != name || table.Col(name) != i {
			t.Errorf("column %d = %q, lookup %d", i, table.Columns[i], table.Col(name))
		}
	}
	if table.Col("absent") != -1 {
		t.Error("absent column was found")
	}
	for _, row := range table.Rows {
		if len(row) != len(columns) {
			t.Fatalf("row width = %d", len(row))
		}
	}
}

func TestFixtureReadErrors(t *testing.T) {
	for _, tc := range []struct {
		name, text string
		wantError  bool
	}{
		{"missing", "a\tb\nvalue\n", true},
		{"extra", "a\tb\n1\t2\t3\n", true},
		{"empty", "", true},
		{"comments", "# no header\n", true},
		{"empty field", "# comment\na\tb\n1\t\n# middle comment\n", false},
		{"long line", "a\n" + strings.Repeat("x", 70000) + "\n", false},
	} {
		t.Run(tc.name, func(t *testing.T) {
			path := filepath.Join(t.TempDir(), "table.tsv")
			if err := os.WriteFile(path, []byte(tc.text), 0o600); err != nil {
				t.Fatal(err)
			}
			table, err := fixture.Read(path)
			if (err != nil) != tc.wantError {
				t.Fatalf("Read error = %v", err)
			}
			if !tc.wantError && len(table.Rows) != 1 {
				t.Fatalf("rows = %d", len(table.Rows))
			}
		})
	}
	if _, err := fixture.Read(filepath.Join(t.TempDir(), "absent")); err == nil {
		t.Error("missing file was accepted")
	}
}

func TestFixtureFloat(t *testing.T) {
	for _, tc := range []struct {
		field       string
		want        float64
		ok, invalid bool
	}{
		{"-", 0, false, false},
		{"1.25", 1.25, true, false},
		{"nan", math.NaN(), true, false},
		{"inf", math.Inf(1), true, false},
		{"-inf", math.Inf(-1), true, false},
		{"bad", 0, false, true},
		{"", 0, false, true},
	} {
		t.Run(tc.field, func(t *testing.T) {
			got, ok, err := fixture.Float(tc.field)
			if (err != nil) != tc.invalid || ok != tc.ok {
				t.Fatalf("Float = %v, %v, %v", got, ok, err)
			}
			if tc.ok && got != tc.want && !(math.IsNaN(got) && math.IsNaN(tc.want)) {
				t.Errorf("value = %v, want %v", got, tc.want)
			}
		})
	}
}

func TestFixtureFloats(t *testing.T) {
	values, err := fixture.Floats("1.25;inf;nan;-inf", ";")
	if err != nil {
		t.Fatal(err)
	}
	if len(values) != 4 || values[0] != 1.25 || !math.IsInf(values[1], 1) || !math.IsNaN(values[2]) || !math.IsInf(values[3], -1) {
		t.Fatalf("values = %v", values)
	}
	values, err = fixture.Floats("-", ",")
	if err != nil || len(values) != 0 {
		t.Fatalf("absent list = %v, %v", values, err)
	}
	for _, field := range []string{"bad", "1,-", "1,", ""} {
		if _, err := fixture.Floats(field, ","); err == nil {
			t.Errorf("accepted %q", field)
		}
	}
}

func ExampleInvalidInputError() {
	err := &InvalidInputError{Name: "n", Reason: "must be positive"}
	fmt.Println(err.Error(), err.Is(ErrInvalidInput))
	// Output: n: must be positive true
}

func ExampleLengthError() {
	err := &LengthError{Name: "a", Expected: 4, Found: 3}
	fmt.Println(err.Error(), err.Is(ErrLength))
	// Output: a: length 3, expected 4 true
}

func ExampleOverflowError() {
	err := &OverflowError{Function: "determinant"}
	fmt.Println(err.Error(), err.Is(ErrOverflow))
	// Output: determinant: the value does not fit true
}

func ExampleSingularError() {
	err := &SingularError{}
	fmt.Println(err.Error(), err.Is(ErrSingular))
	// Output: a: the matrix is singular true
}

func ExampleWriteError() {
	err := &WriteError{}
	fmt.Println(err.Error(), err.Is(ErrWrite))
	// Output: the writer reported an error true
}

func Example() {
	table, err := fixture.Read("../tests/fixtures/values.tsv")
	if err != nil {
		fmt.Println(err)
		return
	}
	fmt.Println(table.Col("function"), len(table.Rows))
	value, ok, err := fixture.Float("1.25")
	fmt.Println(value, ok, err)
	values, err := fixture.Floats("1,2", ",")
	fmt.Println(values, err)
	// Output:
	// 0 501
	// 1.25 true <nil>
	// [1 2] <nil>
}
