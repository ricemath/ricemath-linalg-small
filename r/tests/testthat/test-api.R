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

# Given spaces.tsv, when R calls C, then the exact results agree; each function rejects bad input.
test_that("space functions replay their fixtures and reject bad input", {
  fixture <- file.path(dirname(Sys.getenv("RICEMATH_FIXTURES")), "spaces.tsv")
  expect_true(file.exists(fixture))
  cases <- read.delim(fixture, skip = 1, colClasses = "character",
                     check.names = FALSE, na.strings = NULL)
  parts <- function(x) if (!nzchar(x)) character() else strsplit(x, ",", fixed = TRUE)[[1]]
  as_text <- function(r) {
    paste(ifelse(r$denominators == "1", r$numerators, paste0(r$numerators, "/", r$denominators)),
          collapse = ",")
  }
  seen <- 0L
  for (i in seq_len(nrow(cases))) {
    row <- cases[i, ]
    f <- strsplit(row$args, ";", fixed = TRUE)[[1]]
    name <- row[["function"]]
    if (name == "inverse") {
      if (nzchar(row$error)) next
      expect_identical(as_text(rmathlinalgsmall::inverse(parts(f[2]), as.integer(f[1]))), row$value)
    } else if (name == "rank_nullity") {
      got <- rmathlinalgsmall::rank_nullity(parts(f[3]), as.integer(f[1]), as.integer(f[2]))
      expect_identical(paste(got$rank, got$nullity, sep = ","), row$value)
    } else if (name == "nullspace_integer") {
      got <- rmathlinalgsmall::nullspace_integer(parts(f[3]), as.integer(f[1]), as.integer(f[2]))
      columns <- as.integer(f[2])
      vectors <- character()
      for (v in seq_len(got$nullity)) {
        vectors <- c(vectors, paste(got$basis[((v - 1L) * columns + 1L):(v * columns)], collapse = ","))
      }
      expect_identical(paste(vectors, collapse = "|"), row$value)
    } else if (name == "least_squares") {
      args <- list(parts(f[3]), as.integer(f[1]), as.integer(f[2]), parts(f[4]))
      if (nzchar(row$error)) {
        expect_error(do.call(rmathlinalgsmall::least_squares_exact, args))
        next
      }
      want <- strsplit(row$value, "|", fixed = TRUE)[[1]]
      x <- do.call(rmathlinalgsmall::least_squares_exact, args)
      expect_identical(as_text(x), want[1])
      res <- do.call(rmathlinalgsmall::residual_exact, c(args, list(x)))
      expect_identical(as_text(res$residual), want[2])
      expect_identical(paste0(res$squared_norm$numerator, ifelse(res$squared_norm$denominator == "1", "",
                              paste0("/", res$squared_norm$denominator))), want[3])
    } else if (name == "positive_definite") {
      expect_identical(rmathlinalgsmall::is_positive_definite_exact(parts(f[2]), as.integer(f[1])),
                       row$value == "true")
    } else {
      stop("unknown fixture")
    }
    seen <- seen + 1L
  }
  expect_gt(seen, 100L)
  six <- c(1, 2, 3, 4, 5, 6)
  singular <- c(1, 2, 2, 4)
  calls <- list(
    function() rmathlinalgsmall::inverse(six, 2),
    function() rmathlinalgsmall::inverse_with_determinant(singular, 2),
    function() rmathlinalgsmall::matrix_power(six, 2, 2),
    function() rmathlinalgsmall::trace(six, 2),
    function() rmathlinalgsmall::transpose(six, 2, 2),
    function() rmathlinalgsmall::multiply(six, 2, 3, 1, 1),
    function() rmathlinalgsmall::identity(-1),
    function() rmathlinalgsmall::is_symmetric(six, 2),
    function() rmathlinalgsmall::is_positive_definite_exact(six, 2),
    function() rmathlinalgsmall::nullspace(six, 2, 2),
    function() rmathlinalgsmall::nullspace_integer(six, 2, 2),
    function() rmathlinalgsmall::column_space(six, 2, 2),
    function() rmathlinalgsmall::row_space(six, 2, 2),
    function() rmathlinalgsmall::rank_nullity(six, 2, 2),
    function() rmathlinalgsmall::solve_general(six, 2, 3, 1),
    function() rmathlinalgsmall::least_squares_exact(singular, 2, 2, c(1, 1)),
    function() rmathlinalgsmall::residual_exact(six, 2, 3, c(1, 2), list(numerators = character(), denominators = character())),
    function() rmathlinalgsmall::projection_matrix(singular, 2, 2)
  )
  for (call in calls) expect_error(call())
  expect_identical(rmathlinalgsmall::trace(c(1, 2, 3, 4), 2), "5")
})
