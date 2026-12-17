library(jsonlite)

describe("create_data() with piecewise decision boundary", {
  it("generates a data frame with x, y, and class columns", {
    coords <- matrix(c(0.2, 0.3, 0.5, 0.6), ncol = 2, byrow = TRUE)

    df <- create_data(coord = coords, n_samples = 50)

    expect_s3_class(df, "data.frame")
    expect_named(df, c("x", "y", "class"))
    expect_equal(nrow(df), 50)
  })

  it("assigns class = \"Above\" when above the boundary and \"Below\" otherwise", {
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

  it("adds the requested number of noise variables before class", {
    for (n_vars in 0:3) {
      out <- add_noise_vars(df, n_vars)
      noise_names <- if (n_vars > 0) paste0("noise", seq_len(n_vars))
      expect_named(out, c("x", "y", noise_names, "class"))
      expect_equal(out$x, df$x)
      expect_equal(out$y, df$y)
      expect_equal(out$class, df$class)
    }
  })

  it("keeps the original column names so results stay composable", {
    out <- add_noise_vars(df, 2)
    expect_named(trim_shape(out), names(out))
    expect_length(classify_boundary(out, coords)$preds, nrow(out))
  })

  it("draws noise from lims when supplied", {
    out <- add_noise_vars(df, 2, seed = 1, lims = c(10, 20))
    expect_true(all(out$noise1 >= 10 & out$noise1 <= 20))
    expect_true(all(out$noise2 >= 10 & out$noise2 <= 20))
  })

  it("is reproducible when a seed is given", {
    expect_identical(add_noise_vars(df, 2, seed = 1), add_noise_vars(df, 2, seed = 1))
  })

  it("validates its inputs", {
    expect_error(add_noise_vars(df[, c("x", "y")]), "class")
    expect_error(add_noise_vars(df, -1))
    expect_error(add_noise_vars(df, 1.5))
    expect_error(add_noise_vars(df, NA))
    expect_error(add_noise_vars(df, Inf))
    expect_error(add_noise_vars(df, 2, lims = c(1, NA)))
    expect_error(add_noise_vars(df, 2, lims = c(1, 1)))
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
    expect_error(trim_shape(df, r = NA), "between -0.9 and 0.9")
  })

  it("honours the cutoff argument", {
    tight <- trim_shape(df, cutoff = 1)
    loose <- trim_shape(df, cutoff = 10)
    expect_lt(nrow(tight), nrow(loose))
    expect_error(trim_shape(df, cutoff = 0), "cutoff")
    expect_error(trim_shape(df, cutoff = NA), "cutoff")
  })

  it("never returns rows with missing or non-finite coordinates", {
    df_na <- df
    df_na$x[1] <- NA
    df_na$y[2] <- NA
    out <- trim_shape(df_na)
    expect_false(anyNA(out$x))
    expect_false(anyNA(out$y))
    expect_false(anyNA(out$class))
    expect_equal(nrow(out), nrow(trim_shape(df)) - 2)
  })

  it("rejects data without variation", {
    flat <- data.frame(x = rep(0.5, 5), y = c(0.1, 0.2, 0.3, 0.4, 0.5),
                       class = rep("Above", 5))
    expect_error(trim_shape(flat), "non-zero variance")
    expect_error(trim_shape(df[1, , drop = FALSE]), "at least two rows")
  })
})
