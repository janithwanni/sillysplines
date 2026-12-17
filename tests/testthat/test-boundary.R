test_that("classify_boundary works with basic linear boundary", {
  data <- data.frame(
    x = c(1, 2, 3, 4, 5),
    y = c(1, 4, 3, 5, 2)
  )

  boundary <- data.frame(
    x = c(1, 5),
    y = c(2, 4)
  )

  result <- classify_boundary(data, boundary)

  expect_type(result, "list")
  expect_equal(names(result), c("preds", "advantage"))
  expect_length(result$preds, nrow(data))
  expect_length(result$advantage, nrow(data))
  expect_equal(result$preds, c("Below", "Above", "Below", "Above", "Below"))
})

test_that("classify_boundary works with custom class labels", {
  data <- data.frame(x = c(1, 2, 3), y = c(1, 3, 2))
  boundary <- data.frame(x = c(1, 3), y = c(2, 2))

  result <- classify_boundary(data, boundary, classes = c("High", "Low"))

  expect_equal(result$preds, c("Low", "High", "Low"))
})

test_that("classify_boundary handles points on the boundary", {
  data <- data.frame(x = c(1, 2, 3), y = c(2, 3, 4))
  boundary <- data.frame(x = c(1, 2, 3), y = c(2, 3, 4))

  result <- classify_boundary(data, boundary)

  # Points exactly on boundary should be classified as "Below" (second class)
  expect_equal(result$preds, c("Below", "Below", "Below"))
})

test_that("classify_boundary works with complex multi-segment boundary", {
  data <- data.frame(
    x = c(1, 1.5, 2, 2.5, 3, 3.5, 4),
    y = c(1, 2.5, 2, 1.5, 3, 3.5, 2)
  )

  boundary <- data.frame(
    x = c(1, 2, 3, 4),
    y = c(2, 3, 2, 3)
  )

  result <- classify_boundary(data, boundary)

  expect_length(result$preds, nrow(data))
  expect_true(all(result$preds %in% c("Above", "Below")))
})

test_that("classify_boundary extrapolates beyond boundary range", {
  data <- data.frame(
    x = c(0, 1, 2, 3, 6), # x values outside [1, 5]
    y = c(1, 2, 3, 4, 5)
  )

  boundary <- data.frame(
    x = c(1, 5),
    y = c(2, 4)
  )

  result <- classify_boundary(data, boundary)

  # Boundary is held flat for x = 0 and x = 6
  expect_length(result$preds, nrow(data))
  expect_type(result$preds, "character")
})


test_that("classify_boundary works with matrix input for boundary", {
  data <- data.frame(x = c(1, 2, 3), y = c(2, 4, 3))
  boundary <- matrix(c(1, 3, 2, 4), ncol = 2)

  result <- classify_boundary(data, boundary)

  expect_length(result$preds, nrow(data))
  expect_type(result$preds, "character")
})

test_that("classify_boundary accepts a matrix for data", {
  data <- cbind(x = c(1, 2, 3), y = c(1, 4, 2))
  boundary <- data.frame(x = c(1, 3), y = c(2, 2))

  result <- classify_boundary(data, boundary)

  expect_equal(result$preds, c("Below", "Above", "Below"))
})

test_that("classify_boundary holds the boundary flat beyond its range", {
  data <- data.frame(x = c(0, 6), y = c(2.1, 3.9))
  boundary <- data.frame(x = c(1, 5), y = c(2, 4))

  result <- classify_boundary(data, boundary)

  expect_equal(result$advantage, c(0.1, -0.1))
})

test_that("classify_boundary handles single point data", {
  data <- data.frame(x = 2, y = 5)
  boundary <- data.frame(x = c(1, 3), y = c(2, 4))

  result <- classify_boundary(data, boundary)

  expect_length(result$preds, 1)
  expect_equal(result$preds, "Above")
})

test_that("classify_boundary handles horizontal boundary", {
  data <- data.frame(x = c(1, 2, 3), y = c(2, 3, 1))
  boundary <- data.frame(x = c(1, 3), y = c(2, 2))

  result <- classify_boundary(data, boundary)

  expect_equal(result$preds, c("Below", "Above", "Below"))
})

test_that("classify_boundary handles vertical-like steep boundary", {
  data <- data.frame(x = c(1, 1.01, 2), y = c(1, 5, 3))
  boundary <- data.frame(x = c(1, 1.01, 2), y = c(1, 10, 5))

  result <- classify_boundary(data, boundary)

  expect_length(result$preds, nrow(data))
  expect_type(result$preds, "character")
})

# Error handling tests
test_that("classify_boundary validates data input", {
  boundary <- data.frame(x = c(1, 3), y = c(2, 4))

  expect_error(
    classify_boundary(list(x = 1, y = 2), boundary),
    "'data' must be a data frame or matrix"
  )
})

test_that("classify_boundary requires x and y columns in data", {
  data <- data.frame(a = c(1, 2), b = c(3, 4))
  boundary <- data.frame(x = c(1, 3), y = c(2, 4))

  expect_error(
    classify_boundary(data, boundary),
    "'data' must contain columns named 'x' and 'y'"
  )
})

test_that("classify_boundary validates boundary_coord columns", {
  data <- data.frame(x = c(1, 2), y = c(3, 4))

  expect_error(
    classify_boundary(data, data.frame(x = c(1, 2))),
    "'boundary_coord' must have exactly 2 columns"
  )

  expect_error(
    classify_boundary(data, data.frame(x = c(1, 2), y = c(3, 4), z = c(5, 6))),
    "'boundary_coord' must have exactly 2 columns"
  )
})

test_that("classify_boundary validates classes length", {
  data <- data.frame(x = c(1, 2), y = c(3, 4))
  boundary <- data.frame(x = c(1, 3), y = c(2, 4))

  expect_error(
    classify_boundary(data, boundary, classes = c("Only one")),
    "'classes' must be a character vector of length 2"
  )

  expect_error(
    classify_boundary(data, boundary, classes = c("One", "Two", "Three")),
    "'classes' must be a character vector of length 2"
  )
})

test_that("classify_boundary handles NA values appropriately", {
  data <- data.frame(x = c(1, 2, NA, 4), y = c(2, 3, 4, 5))
  boundary <- data.frame(x = c(1, 4), y = c(2, 4))

  result <- classify_boundary(data, boundary)

  # approxfun will return NA for NA input
  expect_true(is.na(result$preds[3]))
  expect_false(is.na(result$preds[1]))
})

test_that("classify_boundary works with descending x coordinates in boundary", {
  data <- data.frame(x = c(1, 2, 3), y = c(1, 3, 2))

  # A descending boundary is sorted internally, so it must give the same
  # answer as the equivalent ascending boundary
  descending <- data.frame(x = c(3, 2, 1), y = c(4, 3, 2))
  ascending <- data.frame(x = c(1, 2, 3), y = c(2, 3, 4))

  expect_equal(
    classify_boundary(data, descending),
    classify_boundary(data, ascending)
  )

  # Boundary is y = 2 + x - 1 at x = 1 and x = 3 (held flat outside), so
  # boundary_y is 2, 3, 4 and advantage is -1, 0, -2
  result <- classify_boundary(data, ascending)
  expect_identical(result$preds, c("Below", "Below", "Below"))
  expect_equal(result$advantage, c(-1, 0, -2))
})

test_that("classify_boundary rejects duplicate boundary x-coordinates", {
  data <- data.frame(x = c(1, 2), y = c(3, 4))
  boundary <- data.frame(x = c(1, 1, 3), y = c(2, 2.5, 4))

  expect_error(
    classify_boundary(data, boundary),
    "x-coordinates must be distinct"
  )
})

test_that("classify_boundary rejects a boundary with fewer than two points", {
  data <- data.frame(x = c(1, 2), y = c(3, 4))

  expect_error(
    classify_boundary(data, data.frame(x = 1, y = 2)),
    "at least two points"
  )
})

test_that("classify_boundary rejects non-numeric and non-finite boundaries", {
  data <- data.frame(x = c(1, 2), y = c(3, 4))

  expect_error(
    classify_boundary(data, data.frame(x = c("1", "3"), y = c(2, 4))),
    "must be numeric"
  )

  expect_error(
    classify_boundary(data, data.frame(x = c(1, NA), y = c(2, 4))),
    "missing or non-finite"
  )

  expect_error(
    classify_boundary(data, data.frame(x = c(1, Inf), y = c(2, 4))),
    "missing or non-finite"
  )

  expect_error(
    classify_boundary(
      data.frame(x = c("a", "b"), y = c(1, 2)),
      data.frame(x = c(1, 3), y = c(2, 4))
    ),
    "must be numeric"
  )
})

test_that("classify_boundary requires character class labels", {
  data <- data.frame(x = c(1, 2), y = c(3, 4))
  boundary <- data.frame(x = c(1, 3), y = c(2, 4))

  expect_error(
    classify_boundary(data, boundary, classes = c(1, 2)),
    "'classes' must be a character vector of length 2"
  )

  expect_error(
    classify_boundary(data, boundary, classes = c("Above", NA)),
    "'classes' must be a character vector of length 2"
  )
})

test_that("classify_boundary returns a character vector for empty data", {
  boundary <- data.frame(x = c(1, 3), y = c(2, 4))
  empty <- data.frame(x = numeric(0), y = numeric(0))

  result <- classify_boundary(empty, boundary)

  expect_identical(result$preds, character(0))
  expect_identical(result$advantage, numeric(0))
})

test_that("classify_boundary preserves order of input data", {
  data <- data.frame(
    x = c(5, 1, 3, 2, 4),
    y = c(4, 2, 3, 2.5, 3.5)
  )
  boundary <- data.frame(x = c(1, 5), y = c(2, 4))

  result <- classify_boundary(data, boundary)

  # Result order should match input order
  expect_length(result$preds, 5)
  expect_equal(result$preds[1], ifelse(4 > 4, "Above", "Below")) # x=5, y=4
  expect_equal(result$preds[2], ifelse(2 > 2, "Above", "Below")) # x=1, y=2
})
