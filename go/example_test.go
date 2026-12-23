package linalgsmall_test

import (
	"errors"
	"fmt"
	"math/big"

	linalgsmall "github.com/ricemath/ricemath-linalg-small/go"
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
