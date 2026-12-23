# Given the user page, when its example runs, then its shown output agrees.
lines <- readLines("r/README.md", warn = FALSE)
block <- function(label) {
  start <- match(paste0("```", label), lines)
  stopifnot(!is.na(start))
  finish <- which(seq_along(lines) > start & lines == "```")[1]
  stopifnot(!is.na(finish), finish > start + 1)
  lines[seq.int(start + 1, finish - 1)]
}
actual <- capture.output(eval(parse(text = block("r")), envir = new.env()))
stopifnot(identical(actual, block("text")))
cat("R user page example: OK\n")
