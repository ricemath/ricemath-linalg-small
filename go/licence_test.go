package linalgsmall

import (
	"os"
	"strings"
	"testing"
)

func TestGoDirectoryHoldsTheLicenceFiles(t *testing.T) {
	for _, name := range []string{"LICENSE-MIT", "LICENSE-APACHE", "NOTICE"} {
		root, err := os.ReadFile("../" + name) //nolint:gosec // fixed names
		if err != nil {
			t.Fatal(err)
		}
		own, err := os.ReadFile(name) //nolint:gosec // fixed names
		if err != nil {
			t.Fatal(err)
		}
		if string(root) != string(own) {
			t.Errorf("go/%s differs from %s", name, name)
		}
	}
	mod, err := os.ReadFile("go.mod")
	if err != nil {
		t.Fatal(err)
	}
	if !strings.HasPrefix(string(mod), "module ricemath.com/linalg-small\n") {
		t.Error("go.mod has the wrong module path")
	}
}
