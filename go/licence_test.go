package linalgsmall

import (
	"io/fs"
	"os"
	"strings"
	"testing"
)

func TestGoDirectoryHoldsTheLicenceFiles(t *testing.T) {
	here := os.DirFS(".")
	for _, name := range []string{"LICENSE-MIT", "LICENSE-APACHE", "NOTICE"} {
		own, err := fs.ReadFile(here, name)
		if err != nil {
			t.Fatal(err)
		}
		if string(own) != readText(t, name) {
			t.Errorf("go/%s differs from %s", name, name)
		}
	}
	mod, err := fs.ReadFile(here, "go.mod")
	if err != nil {
		t.Fatal(err)
	}
	if !strings.HasPrefix(string(mod), "module ricemath.com/linalg-small\n") {
		t.Error("go.mod has the wrong module path")
	}
}
