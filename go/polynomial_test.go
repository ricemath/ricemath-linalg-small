package linalgsmall

import (
	"errors"
	"math"
	"math/big"
	"testing"
)

func TestCharacteristicPolynomialReplaysTheFixtures(t *testing.T) {
	replayPolynomial(t, CharacteristicPolynomial).finish(t, 51)
}

// mulMatrices returns the product of two n by n matrices.
func mulMatrices(x, y []*big.Int, n int) []*big.Int {
	z := make([]*big.Int, n*n)
	for i := 0; i < n; i++ {
		for j := 0; j < n; j++ {
			sum := new(big.Int)
			for k := 0; k < n; k++ {
				sum.Add(sum, new(big.Int).Mul(x[i*n+k], y[k*n+j]))
			}
			z[i*n+j] = sum
		}
	}
	return z
}

func TestCayleyHamiltonAndDeterminantForOtherSizes(t *testing.T) {
	state := uint64(12345)
	next := func() int64 {
		state = state*6364136223846793005 + 1442695040888963407
		return int64(state>>60) - 8
	}
	for n := 0; n <= 7; n++ {
		for range 8 {
			a := make([]int64, n*n)
			for i := range a {
				a[i] = next()
			}
			c := make([]big.Int, n+1)
			if err := CharacteristicPolynomial(a, n, make([]big.Int, 2*n*n), c); err != nil {
				t.Fatal(err)
			}
			det, err := Determinant(a, n, make([]big.Int, n*n))
			if err != nil || c[0].Int64() != 1 {
				t.Fatalf("%v: %v", a, err)
			}
			want := new(big.Int).Set(det)
			if n%2 == 1 {
				want.Neg(want)
			}
			if c[n].Cmp(want) != 0 {
				t.Fatalf("%v: c[n] %v, want %v", a, &c[n], want)
			}
			// Horner: p(A) = (...(c0 A + c1 I) A + c2 I ...).
			wide := make([]*big.Int, n*n)
			acc := make([]*big.Int, n*n)
			for i := range wide {
				wide[i], acc[i] = big.NewInt(a[i]), new(big.Int)
			}
			for k := range c {
				acc = mulMatrices(acc, wide, n)
				for i := 0; i < n; i++ {
					acc[i*n+i].Add(acc[i*n+i], &c[k])
				}
			}
			for _, x := range acc {
				if x.Sign() != 0 {
					t.Fatalf("Cayley-Hamilton fails for %v", a)
				}
			}
		}
	}
}

func TestCharacteristicPolynomialInputRules(t *testing.T) {
	out := make([]big.Int, 1)
	out[0].SetInt64(7)
	if err := CharacteristicPolynomial(nil, 0, nil, out); err != nil || out[0].Int64() != 1 {
		t.Fatalf("0 by 0: %v %v", err, &out[0])
	}
	named := func(err error, want string) bool {
		var le *LengthError
		return errors.As(err, &le) && le.Name == want
	}
	if err := CharacteristicPolynomial([]int64{1, 2, 3}, 2, make([]big.Int, 8), make([]big.Int, 3)); !named(err, "a") {
		t.Fatalf("a: %v", err)
	}
	if err := CharacteristicPolynomial([]int64{1, 1, 1, 1}, 2, make([]big.Int, 7), make([]big.Int, 3)); !named(err, "work") {
		t.Fatalf("work: %v", err)
	}
	if err := CharacteristicPolynomial([]int64{1, 1, 1, 1}, 2, make([]big.Int, 8), make([]big.Int, 2)); !named(err, "out") {
		t.Fatalf("out: %v", err)
	}
	if err := CharacteristicPolynomial(nil, 0, nil, nil); !named(err, "out") {
		t.Fatalf("empty out: %v", err)
	}
}

func TestCharacteristicPolynomialHugeValuesGiveAnErrorAndNoPanic(t *testing.T) {
	const hi, lo = math.MaxInt64, math.MinInt64
	big3 := []int64{hi, lo, lo, hi, 1, 1, 1, 1, 1}
	if err := CharacteristicPolynomial(big3, 3, make([]big.Int, 18), make([]big.Int, 4)); !errors.Is(err, ErrOverflow) {
		t.Fatalf("3 by 3: %v", err)
	}
	wide := make([]int64, 100)
	for i := range wide {
		wide[i] = hi
	}
	if err := CharacteristicPolynomial(wide, 10, make([]big.Int, 200), make([]big.Int, 11)); !errors.Is(err, ErrOverflow) {
		t.Fatalf("10 by 10: %v", err)
	}
	if err := CharacteristicPolynomial(nil, math.MaxInt, nil, nil); !errors.Is(err, ErrOverflow) {
		t.Fatalf("size: %v", err)
	}
}
