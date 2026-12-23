\name{linalg}
\alias{linalg}
\alias{determinant}
\alias{solve}
\alias{adjugate}
\alias{characteristic_polynomial}
\alias{rank}
\alias{rref}
\title{Exact Linear Algebra for Small Integer Matrices}
\description{Compute exact results for matrices of signed 64-bit integers.
Results and intermediate values must fit in signed 128 bits. No rounding is used.}
\usage{
determinant(a, n)
solve(a, n, b)
adjugate(a, n)
characteristic_polynomial(a, n)
rank(a, rows, columns)
rref(a, rows, columns)
}
\arguments{
\item{a}{A flat vector of dimensionless integers in row order.
Use decimal strings for the full signed 64-bit range.
Ordinary R integers and numeric values of absolute value at most
\code{2^53 - 1} are also accepted. Missing values are errors.
A square matrix needs \code{n * n} entries. A rectangular matrix needs
\code{rows * columns} entries. R matrix objects are not accepted.}
\item{n}{Number of rows and columns of a square matrix.}
\item{b}{Right-hand side of the system. A vector of \code{n} entries,
with the same input rules as \code{a}.}
\item{rows, columns}{Dimensions of a rectangular matrix. Each dimension
must be one nonnegative integer at most 2147483647. Zero is allowed.}
}
\value{
\code{determinant} returns one decimal string. The empty determinant is 1.
\code{solve} returns a list with \code{numerators} and \code{denominator}.
Both use decimal strings. The denominator is positive. All values have no
common factor. The empty solution has no numerators and denominator 1.
\code{adjugate} returns a vector of decimal strings in row order.
It accepts singular matrices. The empty adjugate has no entries.
\code{characteristic_polynomial} returns decimal strings for the coefficients
of det(x I - A), highest power first. The empty polynomial is 1.
\code{rank} returns one R integer. Empty matrices have rank zero.
\code{rref} returns a list with the integer \code{rank} and decimal-string
vectors \code{numerators} and \code{denominators} in row order.
Each fraction is reduced and its denominator is positive. Zero is 0/1.
Empty matrices have no fractions.
}
\details{
The package owns the scratch and output buffers.
All functions raise R errors for bad inputs or arithmetic overflow.
An error states the argument and the reason.
Errors returned by the C library also state its numeric status.
A singular matrix raises an error in \code{solve}.
Use the package prefix to distinguish these calls from R functions
with the same names.
}
\examples{
stopifnot(identical(rmathlinalgsmall::determinant(c(3, 8, 4, 6), 2), "-14"))
stopifnot(identical(rmathlinalgsmall::solve("2", 1, "3"),
                   list(numerators = "3", denominator = "2")))
stopifnot(identical(rmathlinalgsmall::adjugate("2", 1), "1"))
stopifnot(identical(rmathlinalgsmall::characteristic_polynomial("2", 1),
                   c("1", "-2")))
stopifnot(identical(rmathlinalgsmall::rank(c(1, 2, 2, 4), 2, 2), 1L))
stopifnot(identical(rmathlinalgsmall::rref(c(1, 2), 1, 2),
                   list(rank = 1L, numerators = c("1", "2"),
                        denominators = c("1", "1"))))
}
