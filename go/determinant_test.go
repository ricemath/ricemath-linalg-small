package linalgsmall

import (
	"errors"
	"math/big"
	"testing"
)

func TestDeterminantReplaysTheFixtures(t *testing.T) {
	replayDeterminant(t, Determinant).finish(t, 71)
}

func TestDeterminantInputRules(t *testing.T) {
	d, err := Determinant(nil, 0, nil)
	if err != nil || d.Cmp(big.NewInt(1)) != 0 {
		t.Fatalf("0 by 0: %v %v", d, err)
	}
	var le *LengthError
	if _, err := Determinant([]int64{1, 2, 3}, 2, make([]big.Int, 4)); !errors.As(err, &le) || le.Name != "a" {
		t.Fatalf("a: %v", err)
	}
	if _, err := Determinant([]int64{1, 2, 3, 4}, 2, make([]big.Int, 3)); !errors.As(err, &le) || le.Name != "work" {
		t.Fatalf("work: %v", err)
	}
	if _, err := Determinant(nil, -1, nil); !errors.Is(err, ErrInvalidInput) {
		t.Fatalf("negative n: %v", err)
	}
	if _, err := Determinant(nil, 1<<62, nil); !errors.Is(err, ErrOverflow) {
		t.Fatalf("size overflow: %v", err)
	}
}
