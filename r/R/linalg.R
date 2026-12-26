# Convert only values that R can represent without rounding.
.entries <- function(x, name) {
  fail <- function(reason) stop(paste0(name, ": ", reason), call. = FALSE)
  if (is.object(x) || !is.null(dim(x))) fail("use a flat vector in row order")
  if (is.character(x)) return(x)
  if (!is.integer(x) && !is.double(x)) fail("entries must be integers or decimal strings")
  if (anyNA(x) || any(!is.finite(x)) || any(x != trunc(x))) fail("entries must be finite integers")
  if (any(abs(x) > 2^53 - 1)) fail("use decimal strings above 2^53 - 1")
  sprintf("%.0f", x)
}

.dimension <- function(x, name) {
  if ((!is.integer(x) && !is.double(x)) || is.object(x) || length(x) != 1L ||
      is.na(x) || !is.finite(x) || x < 0 || x != trunc(x) || x > .Machine$integer.max) {
    stop(paste0(name, ": use one nonnegative integer at most 2147483647"), call. = FALSE)
  }
  as.integer(x)
}

.compute <- function(op, a, rows, columns, b = character()) {
  .Call(C_rm_compute, op, .entries(a, "a"), rows, columns, .entries(b, "b"))
}

#' Exact determinant of a square matrix.
#' Inputs are dimensionless integers in row order. Errors report bad input or overflow.
#' @examples determinant(c(3, 8, 4, 6), 2)
determinant <- function(a, n) {
  n <- .dimension(n, "n")
  .compute(0L, a, n, n)
}

#' Exact solution with numerators and one positive common denominator.
#' Errors report bad input, a singular matrix or overflow.
#' @examples solve("2", 1, "3")
solve <- function(a, n, b) {
  n <- .dimension(n, "n")
  .compute(1L, a, n, n, b)
}

#' Adjugate in row order, including singular matrices.
#' Errors report bad input or overflow. All values are dimensionless integers.
#' @examples adjugate("2", 1)
adjugate <- function(a, n) {
  n <- .dimension(n, "n")
  .compute(2L, a, n, n)
}

#' Coefficients of det(x I - A), highest power first.
#' Errors report bad input or overflow. All values are dimensionless integers.
#' @examples characteristic_polynomial("2", 1)
characteristic_polynomial <- function(a, n) {
  n <- .dimension(n, "n")
  .compute(3L, a, n, n)
}

#' Rank over the rationals, as an R integer.
#' Errors report bad input or overflow. Empty matrices have rank zero.
#' @examples rank(c(1, 2, 2, 4), 2, 2)
rank <- function(a, rows, columns) {
  .compute(4L, a, .dimension(rows, "rows"), .dimension(columns, "columns"))
}

#' Reduced row echelon form with exact fractions in row order and the rank.
#' Errors report bad input or overflow. Each denominator is positive.
#' @examples rref(c(1, 2), 1, 2)
rref <- function(a, rows, columns) {
  .compute(5L, a, .dimension(rows, "rows"), .dimension(columns, "columns"))
}

# One shared path to the C library for the 18 exact matrix functions.
# Fractions are lists with numerators and denominators as decimal strings.
.space <- function(op, a, rows, columns, capacity, b = character(), x = NULL, param = 0) {
  if (!is.null(x) && (!is.list(x) || is.null(x$numerators) || is.null(x$denominators))) {
    stop("x: use a list with numerators and denominators", call. = FALSE)
  }
  capacity <- suppressWarnings(as.numeric(capacity))
  if (is.na(capacity) || capacity > 2^24) stop("out: size does not fit", call. = FALSE)
  xn <- if (is.null(x)) character() else .entries(x$numerators, "x")
  xd <- if (is.null(x)) character() else .entries(x$denominators, "x")
  .Call(C_rm_space, as.integer(op), .entries(a, "a"), rows, columns, .entries(b, "b"),
        xn, xd, .entries(param, "param"), as.integer(capacity))
}

.fractions <- function(r, keep = seq_along(r$numerators)) {
  list(numerators = r$numerators[keep], denominators = r$denominators[keep])
}

.square <- function(op, a, n, capacity = n * n, param = 0) {
  n <- .dimension(n, "n")
  .space(op, a, n, n, capacity, param = param)
}

#' Exact inverse of a square matrix, as fractions in row order.
#' Errors report a matrix that is not square, a singular matrix or overflow.
#' @examples inverse(c(2, 1, 5, 3), 2)
inverse <- function(a, n) {
  n <- .dimension(n, "n")
  .fractions(.space(0L, a, n, n, n * n))
}

#' Exact inverse and determinant of a square matrix.
#' Errors report a matrix that is not square, a singular matrix or overflow.
#' @examples inverse_with_determinant(c(2, 0, 0, 2), 2)
inverse_with_determinant <- function(a, n) {
  n <- .dimension(n, "n")
  r <- .space(1L, a, n, n, n * n + 1)
  last <- length(r$numerators)
  list(inverse = .fractions(r, seq_len(last - 1L)), determinant = r$numerators[last])
}

#' A square matrix to an integer power. A negative power uses the inverse.
#' Errors report a matrix that is not square, a singular matrix or overflow.
#' @examples matrix_power(c(1, 1, 0, 1), 2, 2)
matrix_power <- function(a, n, power) {
  n <- .dimension(n, "n")
  .fractions(.space(2L, a, n, n, n * n, param = power))
}

#' Trace of a square matrix, as a decimal string.
#' Errors report a matrix that is not square or overflow.
#' @examples trace(c(1, 2, 3, 4), 2)
trace <- function(a, n) {
  n <- .dimension(n, "n")
  .space(3L, a, n, n, 1)$numerators
}

#' Transpose of a matrix, as decimal strings in row order.
#' Errors report a wrong length.
#' @examples transpose(c(1, 2, 3, 4, 5, 6), 2, 3)
transpose <- function(a, rows, columns) {
  rows <- .dimension(rows, "rows")
  columns <- .dimension(columns, "columns")
  .space(4L, a, rows, columns, rows * columns)$numerators
}

#' Product of a rows by k matrix and a k by columns matrix, as decimal strings.
#' Errors report a wrong length or overflow.
#' @examples multiply(c(1, 2), 1, 2, c(3, 4), 1)
multiply <- function(a, rows, k, b, columns) {
  rows <- .dimension(rows, "rows")
  k <- .dimension(k, "k")
  columns <- .dimension(columns, "columns")
  .space(5L, a, rows, k, rows * columns, b = b, param = columns)$numerators
}

#' The n by n identity matrix, as decimal strings in row order.
#' Errors report a negative dimension.
#' @examples identity(2)
identity <- function(n) {
  n <- .dimension(n, "n")
  .space(6L, character(), 0L, 0L, n * n, param = n)$numerators
}

#' TRUE when a square matrix equals its transpose.
#' Errors report a matrix that is not square.
#' @examples is_symmetric(c(1, 2, 2, 1), 2)
is_symmetric <- function(a, n) {
  n <- .dimension(n, "n")
  .space(7L, a, n, n, 0)$count == 1L
}

#' TRUE when a square matrix is symmetric and positive definite, tested exactly.
#' Errors report a matrix that is not square or overflow.
#' @examples is_positive_definite_exact(c(2, 0, 0, 2), 2)
is_positive_definite_exact <- function(a, n) {
  n <- .dimension(n, "n")
  .space(8L, a, n, n, 0)$count == 1L
}

#' Basis of the null space: fractions of the basis vectors in row order, and the nullity.
#' Errors report a wrong length or overflow.
#' @examples nullspace(c(1, 1), 1, 2)
nullspace <- function(a, rows, columns) {
  rows <- .dimension(rows, "rows")
  columns <- .dimension(columns, "columns")
  r <- .space(9L, a, rows, columns, columns * columns)
  c(.fractions(r), list(nullity = r$count))
}

#' Null space basis of whole numbers with no common factor in a vector, and the nullity.
#' Errors report a wrong length or overflow.
#' @examples nullspace_integer(c(1, 1), 1, 2)
nullspace_integer <- function(a, rows, columns) {
  rows <- .dimension(rows, "rows")
  columns <- .dimension(columns, "columns")
  r <- .space(10L, a, rows, columns, columns * columns)
  list(basis = r$numerators, nullity = r$count)
}

#' Pivot columns of a matrix as a basis of its column space, and the rank.
#' Errors report a wrong length or overflow.
#' @examples column_space(c(1, 2, 2, 4), 2, 2)
column_space <- function(a, rows, columns) {
  rows <- .dimension(rows, "rows")
  columns <- .dimension(columns, "columns")
  r <- .space(11L, a, rows, columns, rows * columns)
  list(basis = r$numerators, rank = r$count)
}

#' Nonzero rows of the reduced row echelon form as a basis of the row space, and the rank.
#' Errors report a wrong length or overflow.
#' @examples row_space(c(1, 2, 2, 4), 2, 2)
row_space <- function(a, rows, columns) {
  rows <- .dimension(rows, "rows")
  columns <- .dimension(columns, "columns")
  r <- .space(12L, a, rows, columns, rows * columns)
  c(.fractions(r), list(rank = r$count))
}

#' Rank and nullity of a matrix.
#' Errors report a wrong length or overflow.
#' @examples rank_nullity(c(1, 2, 2, 4), 2, 2)
rank_nullity <- function(a, rows, columns) {
  rows <- .dimension(rows, "rows")
  columns <- .dimension(columns, "columns")
  r <- .space(13L, a, rows, columns, 1)
  list(rank = r$count, nullity = as.integer(r$numerators))
}

#' All solutions of A x = b: a particular solution and a null space basis, or NULL.
#' Errors report a wrong length or overflow. NULL means that the system has no solution.
#' @examples solve_general(c(2), 1, 1, c(3))
solve_general <- function(a, rows, columns, b) {
  rows <- .dimension(rows, "rows")
  columns <- .dimension(columns, "columns")
  r <- .space(14L, a, rows, columns, columns + columns * columns, b = b)
  if (r$count == 0L) return(NULL)
  list(particular = .fractions(r, seq_len(columns)),
       basis = .fractions(r, seq_along(r$numerators)[-seq_len(columns)]))
}

#' Exact least-squares solution of A x = b for a matrix of full column rank.
#' Errors report a rank that is not full, a wrong length or overflow.
#' @examples least_squares_exact(c(1, 1), 2, 1, c(1, 3))
least_squares_exact <- function(a, rows, columns, b) {
  rows <- .dimension(rows, "rows")
  columns <- .dimension(columns, "columns")
  .fractions(.space(15L, a, rows, columns, columns, b = b))
}

#' Residual b - A x and its squared length. The list x has numerators and denominators.
#' Errors report a wrong length or overflow.
#' @examples residual_exact(c(1), 1, 1, c(3), list(numerators = "2", denominators = "1"))
residual_exact <- function(a, rows, columns, b, x) {
  rows <- .dimension(rows, "rows")
  columns <- .dimension(columns, "columns")
  r <- .space(16L, a, rows, columns, rows + 1, b = b, x = x)
  last <- length(r$numerators)
  list(residual = .fractions(r, seq_len(last - 1L)),
       squared_norm = list(numerator = r$numerators[last], denominator = r$denominators[last]))
}

#' Exact matrix of the projection onto the column space, for full column rank.
#' Errors report a rank that is not full, a wrong length or overflow.
#' @examples projection_matrix(c(1, 0), 2, 1)
projection_matrix <- function(a, rows, columns) {
  rows <- .dimension(rows, "rows")
  columns <- .dimension(columns, "columns")
  .fractions(.space(17L, a, rows, columns, rows * rows))
}
