package linalgsmall

import (
	"errors"
	"fmt"
)

var (
	// ErrInvalidInput identifies an argument that breaks an input rule.
	ErrInvalidInput = errors.New("invalid input")
	// ErrLength identifies a slice with the wrong length.
	ErrLength = errors.New("incorrect length")
	// ErrOverflow identifies an exact value that does not fit in its type.
	ErrOverflow = errors.New("overflow")
	// ErrSingular identifies a matrix with no single solution.
	ErrSingular = errors.New("singular matrix")
	// ErrWrite identifies an error from the caller's writer.
	ErrWrite = errors.New("write error")
)

// InvalidInputError names an argument and the rule it breaks.
type InvalidInputError struct{ Name, Reason string }

// Error returns "name: reason". It cannot fail. See ExampleInvalidInputError.
func (e *InvalidInputError) Error() string { return e.Name + ": " + e.Reason }

// Is matches only ErrInvalidInput. It cannot fail. See ExampleInvalidInputError.
func (*InvalidInputError) Is(target error) bool { return target == ErrInvalidInput }

// LengthError reports the required and actual length of an argument.
type LengthError struct {
	Name            string
	Expected, Found int
}

// Error returns "name: length found, expected expected". It cannot fail.
// See ExampleLengthError.
func (e *LengthError) Error() string {
	return fmt.Sprintf("%s: length %d, expected %d", e.Name, e.Found, e.Expected)
}

// Is matches only ErrLength. It cannot fail. See ExampleLengthError.
func (*LengthError) Is(target error) bool { return target == ErrLength }

// OverflowError names the function whose exact value does not fit.
type OverflowError struct{ Function string }

// Error returns "function: the value does not fit". It cannot fail.
// See ExampleOverflowError.
func (e *OverflowError) Error() string { return e.Function + ": the value does not fit" }

// Is matches only ErrOverflow. It cannot fail. See ExampleOverflowError.
func (*OverflowError) Is(target error) bool { return target == ErrOverflow }

// SingularError reports a matrix with determinant zero.
type SingularError struct{}

// Error returns "a: the matrix is singular". It cannot fail.
// See ExampleSingularError.
func (*SingularError) Error() string { return "a: the matrix is singular" }

// Is matches only ErrSingular. It cannot fail. See ExampleSingularError.
func (*SingularError) Is(target error) bool { return target == ErrSingular }

// WriteError reports an error from the caller's writer.
type WriteError struct{}

// Error returns "the writer reported an error". It cannot fail.
// See ExampleWriteError.
func (*WriteError) Error() string { return "the writer reported an error" }

// Is matches only ErrWrite. It cannot fail. See ExampleWriteError.
func (*WriteError) Is(target error) bool { return target == ErrWrite }

// ErrRankDeficient identifies a matrix without full column rank.
var ErrRankDeficient = errors.New("rank deficient matrix")

// RankDeficientError reports a matrix whose columns depend on each other.
type RankDeficientError struct{}

// Error returns "a: the matrix does not have full column rank". It cannot fail.
func (*RankDeficientError) Error() string { return "a: the matrix does not have full column rank" }

// Is matches only ErrRankDeficient. It cannot fail.
func (*RankDeficientError) Is(target error) bool { return target == ErrRankDeficient }
