package linalgsmall

import (
	"io/fs"
	"os"
	"regexp"
	"strings"
	"testing"
)

const expectedMarker = "<!-- expected output of go/example_test.go -->"

func readText(t *testing.T, name string) string {
	t.Helper()
	data, err := fs.ReadFile(os.DirFS(".."), name)
	if err != nil {
		t.Fatal(err)
	}
	return string(data)
}

// marked returns the dedented code parts between the docs markers, and the
// Output lines of the examples.
func marked(src string) (parts, output []string) {
	var cur []string
	in, out := false, false
	for _, line := range strings.Split(src, "\n") {
		s := strings.TrimSpace(line)
		switch {
		case s == "// docs:start":
			in, cur = true, make([]string, 0, 8)
		case s == "// docs:end":
			in = false
			parts = append(parts, strings.Join(cur, "\n"))
		case s == "// Output:":
			out = true
		case out && strings.HasPrefix(s, "// "):
			output = append(output, strings.TrimPrefix(s, "// "))
		case in:
			cur = append(cur, strings.TrimPrefix(line, "\t"))
		default:
			out = false
		}
	}
	return parts, output
}

func TestDocsGoHoldsTheExample(t *testing.T) {
	doc := readText(t, "go/README.md")
	parts, output := marked(readText(t, "go/example_test.go"))
	if len(parts) != 2 {
		t.Fatalf("marked parts: %d, want 2", len(parts))
	}
	matches := regexp.MustCompile("(?s)```go\n(.*?)```").FindAllStringSubmatch(doc, -1)
	blocks := make([]string, 0, len(matches))
	for _, m := range matches {
		blocks = append(blocks, m[1])
	}
	for _, p := range parts {
		p = strings.TrimSpace(p)
		found := false
		for _, b := range blocks {
			found = found || strings.Contains(b, p)
		}
		if !found {
			t.Errorf("no go block of go/README.md holds this code:\n%s", p)
		}
	}
	_, after, ok := strings.Cut(doc, expectedMarker)
	if !ok {
		t.Fatalf("go/README.md has no line %q", expectedMarker)
	}
	_, body, _ := strings.Cut(after, "```text\n")
	body, _, _ = strings.Cut(body, "```")
	got := strings.Split(strings.TrimRight(body, "\n"), "\n")
	for i, want := range output {
		if i >= len(got) {
			t.Fatalf("output line %d missing in go/README.md: %q", i+1, want)
		}
		if got[i] != want {
			t.Errorf("output line %d: go/README.md has %q, example has %q", i+1, got[i], want)
		}
	}
	if len(got) != len(output) {
		t.Errorf("go/README.md has %d output lines, example has %d", len(got), len(output))
	}
}

func TestDocsGoNamesEveryFunction(t *testing.T) {
	doc := readText(t, "go/README.md")
	for name := range goFunctions {
		if !strings.Contains(doc, "`"+name+"`") {
			t.Errorf("go/README.md does not name the Rust function %s", name)
		}
	}
	for _, name := range []string{"Determinant", "Solve", "Adjugate", "Rank", "Rref", "CharacteristicPolynomial"} {
		if !strings.Contains(doc, "`"+name+"`") {
			t.Errorf("go/README.md does not name the Go function %s", name)
		}
	}
}
