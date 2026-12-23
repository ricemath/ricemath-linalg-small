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
