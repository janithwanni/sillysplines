library(jsonlite)

describe("create_data() with piecewise decision boundary", {
  it("generates a data frame with x, y, and class columns", {
    coords <- matrix(c(0.2, 0.3, 0.5, 0.6), ncol = 2, byrow = TRUE)

    df <- create_data(coord = coords, n_samples = 50)

    expect_s3_class(df, "data.frame")
    expect_named(df, c("x", "y", "class"))
    expect_equal(nrow(df), 50)
  })

  it("assigns class = 1 when above boundary and 0 otherwise", {
    coords <- matrix(
      c(
        0.0,
        0.2,
        0.5,
        0.5,
        1.0,
        0.3
      ),
      ncol = 2,
      byrow = TRUE
    )

    df <- create_data(coord = coords, n_samples = 20)

    # Build boundary interpolator manually (same behavior as approxfun)
    boundary_fn <- stats::approxfun(
      x = coords[, 1],
      y = coords[, 2],
      rule = 2
    )

    expected_class <- ifelse(df$y > boundary_fn(df$x), "Above", "Below")

    expect_identical(df$class, expected_class)
  })

  it("loads coordinate boundaries correctly from a JSON file", {
    tmp <- tempfile(fileext = ".json")

    write_json(
      list(
        c(0.1, 0.3),
        c(0.6, 0.7),
        c(0.9, 0.4)
      ),
      tmp,
      auto_unbox = TRUE
    )

    df <- create_data(coord_filepath = tmp, n_samples = 10)

    expect_s3_class(df, "data.frame")
    expect_equal(nrow(df), 10)
    expect_named(df, c("x", "y", "class"))
  })

  it("labels points on a known boundary consistently with classify_boundary", {
    coords <- matrix(c(0, 0, 1, 1), ncol = 2, byrow = TRUE)

    df <- create_data(coord = coords, n_samples = 200)

    expect_identical(df$class, ifelse(df$y > df$x, "Above", "Below"))
  })

  it("throws an error if both coord and coord_filepath are missing", {
    expect_error(create_data(n_samples = 10))
  })

  it("throws an error if coordinates do not have exactly two columns", {
    bad_coords <- matrix(1:9, 3, 3)
    expect_error(create_data(coord = bad_coords, n_samples = 10))
  })

  it("respects n_samples argument", {
    coords <- matrix(c(0, 0, 1, 1), ncol = 2, byrow = TRUE)

    df <- create_data(coord = coords, n_samples = 123)

    expect_equal(nrow(df), 123)
  })

  it("returns the same data for the same seed, for every type", {
    coords <- matrix(c(-1, -1, 0, 0.5, 1, 1), ncol = 2, byrow = TRUE)
    for (type in c("uniform", "normal", "grid")) {
      expect_identical(
        create_data(coord = coords, n_samples = 50, type = type, seed = 1),
        create_data(coord = coords, n_samples = 50, type = type, seed = 1)
      )
    }
  })

  it("returns floor(sqrt(n_samples))^2 rows for the grid type", {
    coords <- matrix(c(0, 0, 1, 1), ncol = 2, byrow = TRUE)
    expect_equal(nrow(create_data(coord = coords, n_samples = 10, type = "grid")), 9)
  })

  it("rejects an unknown type", {
    coords <- matrix(c(0, 0, 1, 1), ncol = 2, byrow = TRUE)
    expect_error(create_data(coord = coords, type = "Uniform"), "should be one of")
  })

  it("removes only points within the gap", {
    coords <- matrix(c(0, 0, 1, 1), ncol = 2, byrow = TRUE)

    df <- create_data(coord = coords, n_samples = 500, gap = 0.1)

    expect_true(nrow(df) > 0)
    expect_true(nrow(df) < 500)
    expect_true(all(abs(df$y - df$x) >= 0.1))
  })

  it("keeps every point when no point falls within the gap", {
    coords <- matrix(c(0, 0, 1, 1), ncol = 2, byrow = TRUE)

    df <- create_data(coord = coords, n_samples = 5, gap = 1e-9)

    expect_equal(nrow(df), 5)
  })

  it("rejects a negative or too large gap", {
    coords <- matrix(c(0, 0, 1, 1), ncol = 2, byrow = TRUE)
    expect_error(create_data(coord = coords, gap = -0.1))
    expect_error(create_data(coord = coords, gap = 0.3))
  })

  it("samples within xlim and ylim when supplied", {
    coords <- matrix(c(-0.5, 0, 0.5, 0), ncol = 2, byrow = TRUE)

    expect_error(create_data(coord = coords, n_samples = 10), "ylim")

    df <- create_data(
      coord = coords, n_samples = 500, xlim = c(-1, 1), ylim = c(-1, 1)
    )
    expect_true(all(df$x >= -1 & df$x <= 1 & df$y >= -1 & df$y <= 1))
    expect_true(any(df$x < -0.5))
    expect_setequal(unique(df$class), c("Above", "Below"))
  })
})

describe("add_noise_vars()", {
  coords <- matrix(c(0, 0, 1, 1), ncol = 2, byrow = TRUE)
  df <- create_data(coord = coords, n_samples = 20)

  it("adds the requested number of noise variables before x and y", {
    for (n_vars in 0:3) {
      out <- add_noise_vars(df, n_vars)
      expect_named(out, c(paste0("x", seq_len(n_vars + 2)), "class"))
      expect_equal(out[[n_vars + 1]], df$x)
      expect_equal(out[[n_vars + 2]], df$y)
      expect_equal(out$class, df$class)
    }
  })

  it("is reproducible when a seed is given", {
    expect_identical(add_noise_vars(df, 2, seed = 1), add_noise_vars(df, 2, seed = 1))
  })

  it("validates its inputs", {
    expect_error(add_noise_vars(df[, c("x", "y")]), "class")
    expect_error(add_noise_vars(df, -1))
    expect_error(add_noise_vars(df, 1.5))
  })
})

describe("trim_shape()", {
  coords <- matrix(c(0, 0, 1, 1), ncol = 2, byrow = TRUE)
  df <- create_data(coord = coords, n_samples = 500)

  it("returns a subset of the rows with the same columns", {
    out <- trim_shape(df)
    expect_named(out, names(df))
    expect_true(nrow(out) < nrow(df))
    expect_true(all(rownames(out) %in% rownames(df)))
  })

  it("rejects correlations outside (-0.9, 0.9)", {
    expect_error(trim_shape(df, r = 0.95), "between -0.9 and 0.9")
  })
})
