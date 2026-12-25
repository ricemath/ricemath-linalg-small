package linalgsmall_test

import (
	"errors"
	"fmt"
	"math/big"

	linalgsmall "ricemath.com/linalg-small"
)

func ExampleDeterminant() {
	// docs:start
	work := make([]big.Int, 1)
	d, err := linalgsmall.Determinant([]int64{0}, 1, work)
	fmt.Printf("determinant=%s err=%v\n", d.Text(10), err)
	// docs:end
	// Output:
	// determinant=0 err=<nil>
}

func Example_errors() {
	// docs:start
	const big62 = int64(4611686018427387904)
	a := make([]int64, 36)
	for i := range a {
		a[i] = 1
	}
	for i := 0; i < 6; i++ {
		a[i*7] = big62
	}
	_, err := linalgsmall.Determinant(a, 6, make([]big.Int, 36))
	var oe *linalgsmall.OverflowError
	fmt.Printf("is overflow: %v\n", errors.Is(err, linalgsmall.ErrOverflow))
	if errors.As(err, &oe) {
		fmt.Printf("function=%s text=%q\n", oe.Function, err.Error())
	}
	// docs:end
	// Output:
	// is overflow: true
	// function=determinant text="determinant: the value does not fit"
}

func ExampleInverse() {
	out := make([]linalgsmall.Ratio, 4)
	err := linalgsmall.Inverse([]int64{1, 2, 3, 4}, 2, out)
	fmt.Println(err, out[0].Numerator, out[2].Numerator, out[2].Denominator)
	// Output:
	// <nil> -2 3 2
}

func ExampleSolveGeneral() {
	particular := make([]linalgsmall.Ratio, 3)
	basis := make([]linalgsmall.Ratio, 6)
	got, err := linalgsmall.SolveGeneral([]int64{1, 2, 3, 2, 4, 6}, 2, 3, []int64{6, 12}, particular, basis)
	fmt.Println(err, got.Consistent, got.Nullity, particular[0].Numerator)
	// Output:
	// <nil> true 2 6
}
