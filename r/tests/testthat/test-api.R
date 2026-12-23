library(rmathlinalgsmall)

# Given generated cases, when each header function is called, then values agree.
test_that("every generated fixture is replayed", {
  fixture <- Sys.getenv("RICEMATH_FIXTURES")
  expect_true(nzchar(fixture), info = "Set RICEMATH_FIXTURES to tests/fixtures/values.tsv")
  cases <- read.delim(fixture, skip = 1, colClasses = "character",
                     check.names = FALSE, na.strings = NULL)
  split_values <- function(x) {
    if (!nzchar(x)) character() else strsplit(x, ",", fixed = TRUE)[[1]]
  }
  covered <- character()
  for (i in seq_len(nrow(cases))) {
    row <- cases[i, ]
    fields <- strsplit(row$args, ";", fixed = TRUE)[[1]]
    rectangular <- row[["function"]] %in% c("rank", "rref")
    args <- if (rectangular) {
      list(split_values(fields[3]), as.integer(fields[1]), as.integer(fields[2]))
    } else {
      list(split_values(fields[2]), as.integer(fields[1]))
    }
    if (row[["function"]] == "solve") args[[3]] <- split_values(fields[3])
    call <- getExportedValue("rmathlinalgsmall", row[["function"]])
    covered <- union(covered, row[["function"]])
    if (nzchar(row$error)) {
      expect_error(do.call(call, args),
                   if (row$error == "overflow") "does not fit" else "singular")
      next
    }
    actual <- do.call(call, args)
    expected <- split_values(row$value)
    if (row[["function"]] == "rank") {
      expect_identical(actual, as.integer(expected))
    } else if (row[["function"]] == "solve") {
      expect_identical(actual$numerators, head(expected, -1))
      expect_identical(actual$denominator, tail(expected, 1))
    } else if (row[["function"]] == "rref") {
      parts <- strsplit(expected, "/", fixed = TRUE)
      expect_identical(actual$numerators, vapply(parts, `[`, "", 1))
      expect_identical(actual$denominators,
                       vapply(parts, function(x) if (length(x) == 1) "1" else x[2], ""))
      expect_identical(actual$rank, rmathlinalgsmall::rank(args[[1]], args[[2]], args[[3]]))
    } else {
      expect_identical(actual, expected)
    }
  }
  expect_setequal(covered, c("determinant", "solve", "adjugate", "rank", "rref",
                             "characteristic_polynomial"))
})

# Given bad input, when called, then an R error leaves the process usable.
test_that("rejected inputs raise recoverable errors", {
  square <- c("determinant", "adjugate", "characteristic_polynomial")
  for (name in square) {
    call <- getExportedValue("rmathlinalgsmall", name)
    expect_error(call(character(), 1), "a: wrong length")
  }
  for (name in c("rank", "rref")) {
    call <- getExportedValue("rmathlinalgsmall", name)
    expect_error(call(character(), 1, 1), "a: wrong length")
  }
  expect_error(rmathlinalgsmall::solve("1", 1, character()), "b: wrong length")
  expect_error(rmathlinalgsmall::solve("0", 1, "1"), "a: the matrix is singular")
  for (n in list(-1, 0.5, NA_real_, Inf, TRUE, c(1, 1), 2147483648)) {
    expect_error(rmathlinalgsmall::determinant("1", n), "n:")
  }
  for (x in list(NA_character_, "", "1.5", "1e2", " 1", "--1",
                 "9223372036854775808", "-9223372036854775809", "18446744073709551616",
                 NA_integer_, NaN, Inf, 1.5, 2^53, TRUE, list(1), matrix(1))) {
    expect_error(rmathlinalgsmall::determinant(x, 1), "a:")
  }
  expect_identical(rmathlinalgsmall::determinant("1", 1), "1")
})

# Given boundary and empty inputs, when called, then exact values survive.
test_that("integer limits and empty shapes are exact", {
  for (value in c("-9223372036854775808", "9223372036854775807")) {
    expect_identical(rmathlinalgsmall::determinant(value, 1), value)
  }
  expect_identical(rmathlinalgsmall::determinant(c(3, 8, 4, 6), 2), "-14")
  expect_identical(rmathlinalgsmall::determinant(integer(), 0), "1")
  expect_identical(rmathlinalgsmall::solve(integer(), 0, integer()),
                   list(numerators = character(), denominator = "1"))
  expect_identical(rmathlinalgsmall::adjugate(integer(), 0), character())
  expect_identical(rmathlinalgsmall::characteristic_polynomial(integer(), 0), "1")
  for (shape in list(c(0, 0), c(0, 3), c(3, 0))) {
    expect_identical(rmathlinalgsmall::rank(integer(), shape[1], shape[2]), 0L)
    expect_identical(rmathlinalgsmall::rref(integer(), shape[1], shape[2]),
                     list(rank = 0L, numerators = character(), denominators = character()))
  }
})
