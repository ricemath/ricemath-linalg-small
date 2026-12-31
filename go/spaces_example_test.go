package linalgsmall_test

import (
	"fmt"

	linalgsmall "ricemath.com/linalg-small"
)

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
