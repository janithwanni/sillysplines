coords <- matrix(c(0, 0, 1, 1), ncol = 2, byrow = TRUE)

test_that("create_data validates n_samples", {
  expect_error(create_data(coord = coords, n_samples = -1), "n_samples")
  expect_error(create_data(coord = coords, n_samples = 2.5), "n_samples")
  expect_error(create_data(coord = coords, n_samples = NA), "n_samples")
  expect_error(create_data(coord = coords, n_samples = Inf), "n_samples")
  expect_error(create_data(coord = coords, n_samples = "ten"), "n_samples")
})

test_that("create_data returns a zero-row data frame for n_samples = 0", {
  df <- create_data(coord = coords, n_samples = 0)

  expect_s3_class(df, "data.frame")
  expect_named(df, c("x", "y", "class"))
  expect_equal(nrow(df), 0)
  expect_type(df$class, "character")
})

test_that("create_data validates gap and r", {
  expect_error(create_data(coord = coords, gap = NA), "gap")
  expect_error(create_data(coord = coords, gap = c(0, 0.1)), "gap")
  expect_error(create_data(coord = coords, gap = "small"), "gap")
  expect_error(create_data(coord = coords, r = NA), "Correlation")
  expect_error(create_data(coord = coords, r = c(0, 0.5)), "Correlation")
  expect_error(create_data(coord = coords, r = -0.95), "Correlation")

  # the documented bounds are inclusive
  expect_no_error(create_data(coord = coords, n_samples = 5, r = 0.9,
                              type = "normal"))
})

test_that("create_data rejects non-finite and non-numeric coordinates", {
  expect_error(
    create_data(coord = matrix(c(0, 0, NA, 1, 1, 1), ncol = 2, byrow = TRUE)),
    "finite numeric"
  )
  expect_error(
    create_data(coord = matrix(c(0, 0, Inf, 1, 1, 1), ncol = 2, byrow = TRUE)),
    "finite numeric"
  )
  expect_error(
    create_data(coord = matrix(c("a", "b", "c", "d"), ncol = 2)),
    "finite numeric"
  )
  expect_error(create_data(coord = c(0, 0)), "two columns")
})

test_that("create_data accepts coordinates stored as character numbers", {
  coord_chr <- matrix(c("0.2", "0.3", "0.5", "0.6"), ncol = 2, byrow = TRUE)

  df <- create_data(coord = coord_chr, n_samples = 10)

  expect_equal(nrow(df), 10)
  expect_type(df$class, "character")
})

test_that("create_data reads a JSON array of objects", {
  skip_if_not_installed("jsonlite")

  tmp <- tempfile(fileext = ".json")
  on.exit(unlink(tmp), add = TRUE)
  jsonlite::write_json(
    list(list(x = 0.1, y = 0.3), list(x = 0.6, y = 0.7), list(x = 0.9, y = 0.4)),
    tmp,
    auto_unbox = TRUE
  )

  df <- create_data(coord_filepath = tmp, n_samples = 10)

  expect_equal(nrow(df), 10)
  expect_named(df, c("x", "y", "class"))
})

test_that("create_data validates coord_filepath", {
  expect_error(create_data(coord_filepath = tempfile()), "File not found")
  expect_error(create_data(coord_filepath = c("a.json", "b.json")),
               "single file path")
  expect_error(create_data(), "Either 'coord' or 'coord_filepath'")
})

test_that("create_data rejects vertical boundaries", {
  vertical <- matrix(c(0.5, 0, 0.5, 1), ncol = 2, byrow = TRUE)

  expect_error(create_data(coord = vertical), "distinct x-coordinates")
})

test_that("create_data validates xlim and ylim", {
  expect_error(create_data(coord = coords, xlim = 0), "xlim")
  expect_error(create_data(coord = coords, xlim = c(0, NA)), "xlim")
  expect_error(create_data(coord = coords, ylim = c(0, Inf)), "ylim")
  expect_error(create_data(coord = coords, ylim = c("a", "b")), "ylim")

  # reversed limits are normalised rather than silently mis-sampling
  df <- create_data(coord = coords, n_samples = 50, xlim = c(1, -1),
                    ylim = c(1, -1))
  expect_true(all(df$x >= -1 & df$x <= 1))
  expect_true(all(df$y >= -1 & df$y <= 1))
})

test_that("create_data handles very small samples without NaN", {
  df <- create_data(coord = coords, n_samples = 1, type = "normal")

  expect_equal(nrow(df), 1)
  expect_true(all(is.finite(df$x)))
  expect_true(all(is.finite(df$y)))
  expect_false(anyNA(df$class))
})

test_that("sillysplines() does not enable legacy Shiny inputs by default", {
  widget <- sillysplines()

  expect_s3_class(widget, "htmlwidget")
  expect_false(widget$x$props$legacyInputs)
  expect_true(sillysplines(legacyInputs = TRUE)$x$props$legacyInputs)
})
