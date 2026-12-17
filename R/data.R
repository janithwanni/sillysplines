#' Create a 2D Synthetic Dataset With Class Labels
#'
#' Generates a synthetic two-dimensional dataset and labels each point by
#' whether it lies above or below a piecewise linear boundary. The boundary
#' coordinates can be supplied directly as a matrix/data frame or indirectly via
#' a JSON file containing an array of coordinate pairs, such as the one
#' downloaded from [sillysplines()].
#'
#' @param coord A matrix or data frame with two columns (x and y) specifying
#'   the boundary coordinates. Optional if `coord_filepath` is supplied.
#' @param coord_filepath A character string specifying a file path to a JSON
#'   file containing a list/array of coordinate pairs. Optional if `coord` is
#'   supplied.
#' @param type String; How should the points be generated. Can be either
#'   'uniform' (default), 'normal', or 'grid'.
#' @param n_samples Integer; number of synthetic 2D points to generate. For
#'   `type = "grid"` the result has `floor(sqrt(n_samples))^2` points, and a
#'   positive `gap` removes points, so the result can have fewer rows than
#'   `n_samples`.
#' @param seed Integer; Random seed to be used for generating dataset.
#' @param gap Numeric; Value close to 0 defining gap at the boundary, between 0
#'   and 0.2. Points whose vertical distance from the boundary is less than
#'   `gap` are removed. Because the distance is vertical, the same `gap` removes
#'   a narrower band around a steep boundary than around a shallow one.
#' @param r Numeric; Correlation for generating a normal sample, between -0.9
#'   and 0.9 (inclusive), default 0. Ignored unless `type = "normal"`.
#' @param xlim,ylim Numeric vectors of length 2 giving the range the points are
#'   generated in. Default to the range of the boundary coordinates. Supply
#'   these when the boundary does not span the region you want to sample, e.g.
#'   `xlim = c(-1, 1), ylim = c(-1, 1)` for the full [sillysplines()] canvas.
#'
#' @return A data frame with three columns:
#'   \describe{
#'     \item{x}{x-coordinate}
#'     \item{y}{y-coordinate}
#'     \item{class}{Binary class label ("Above" or "Below")}
#'   }
#'
#' @details
#' Points are labelled using [classify_boundary()]: a point is "Above" if its
#' y-coordinate is greater than the boundary's y-value at the point's
#' x-coordinate, and "Below" otherwise. Outside the x-range of the boundary
#' coordinates the boundary is held flat at the nearest endpoint.
#'
#' The boundary coordinates are validated before sampling: they must be finite
#' numbers with distinct x-coordinates. A JSON file may contain an array of
#' pairs (`[[x, y], ...]`) or an array of objects (`[{"x": .., "y": ..}, ...]`).
#'
#' @examples
#'
#' coords <- matrix(c(0.2, 0.3,
#'                    0.4, 0.5,
#'                    0.6, 0.7), ncol = 2, byrow = TRUE)
#'
#' df <- create_data(coord = coords, n_samples = 500, seed = 717)
#' head(df)
#'
#'
#' @export
create_data <- function(
  coord_filepath = NULL,
  coord = NULL,
  n_samples = 10000,
  type = c("uniform", "normal", "grid"),
  seed = 1835,
  gap = 0,
  r = 0,
  xlim = NULL,
  ylim = NULL
) {
  type <- match.arg(type)

  if (
    !is.numeric(n_samples) || length(n_samples) != 1 ||
      !is.finite(n_samples) || n_samples < 0 || n_samples != round(n_samples)
  ) {
    stop("'n_samples' must be a single non-negative integer.")
  }

  if (
    !is.numeric(gap) || length(gap) != 1 || is.na(gap) ||
      gap < 0 || gap > 0.2
  ) {
    stop(
      "Assuming the data is scaled between -1, 1, the gap at the boundary should be between 0 and 0.2."
    )
  }

  if (!is.numeric(r) || length(r) != 1 || is.na(r) || abs(r) > 0.9) {
    stop("Correlation (r) needs to be between -0.9 and 0.9.")
  }

  # Load coordinates from file or object
  if (!is.null(coord_filepath)) {
    if (!is.character(coord_filepath) || length(coord_filepath) != 1) {
      stop("'coord_filepath' must be a single file path.")
    }
    if (!file.exists(coord_filepath)) {
      stop("File not found: ", coord_filepath)
    }
    json_txt <- jsonlite::fromJSON(coord_filepath)
    coord <- as.matrix(json_txt)
  } else if (!is.null(coord)) {
    coord <- as.matrix(coord)
  } else {
    stop("Either 'coord' or 'coord_filepath' must be provided.")
  }

  if (ncol(coord) != 2) {
    stop("Coordinates must have exactly two columns (x,y).")
  }

  if (nrow(coord) < 2) {
    stop("Coordinates must contain at least two points.")
  }

  # JSON input may yield a character matrix (e.g. an array of objects);
  # coerce when safe, then reject anything that is not finite numeric data
  if (!is.numeric(coord)) {
    coord <- matrix(
      suppressWarnings(as.numeric(coord)),
      nrow = nrow(coord),
      ncol = 2,
      dimnames = dimnames(coord)
    )
  }
  if (anyNA(coord) || any(!is.finite(coord))) {
    stop(
      "Coordinates must be finite numeric values (no NA, Inf or non-numeric entries)."
    )
  }

  check_lim <- function(lim, name) {
    if (
      !is.numeric(lim) || length(lim) != 2 || anyNA(lim) ||
        any(!is.finite(lim))
    ) {
      stop(
        "'", name, "' must be a numeric vector of length 2 without missing values."
      )
    }
    range(lim)
  }

  if (is.null(xlim)) xlim <- range(coord[, 1])
  if (is.null(ylim)) ylim <- range(coord[, 2])
  xlim <- check_lim(xlim, "xlim")
  ylim <- check_lim(ylim, "ylim")

  if (anyDuplicated(coord[, 1])) {
    stop("Coordinates must have distinct x-coordinates (a vertical boundary is not supported).")
  }

  if (diff(xlim) == 0 || diff(ylim) == 0) {
    stop(
      "The sampling region has zero width or height. ",
      "Supply 'xlim' and 'ylim' (e.g. a flat boundary needs 'ylim')."
    )
  }
  min_x <- min(xlim)
  max_x <- max(xlim)
  min_y <- min(ylim)
  max_y <- max(ylim)

  # Generate dataset
  if (type == "uniform") {
    df <- withr::with_seed(
      seed,
      data.frame(
        x = stats::runif(n_samples, min = min_x, max = max_x),
        y = stats::runif(n_samples, min = min_y, max = max_y)
      )
    )
  } else if (type == "normal") {
    z <- withr::with_seed(seed, matrix(stats::rnorm(n_samples * 2), ncol = 2))
    vc <- matrix(c(1, r, r, 1), byrow = TRUE, ncol = 2)
    ev <- eigen(vc)
    z <- z %*% (diag(sqrt(ev$values)) %*% t(ev$vectors))

    # Min-max rescale each margin onto the sampling region; guard against
    # zero-width margins (n_samples <= 1)
    rescale <- function(v, lo, hi) {
      if (length(v) == 0) {
        return(numeric(0))
      }
      rng <- range(v)
      if (diff(rng) == 0) {
        return(rep((lo + hi) / 2, length(v)))
      }
      (v - rng[1]) / diff(rng) * (hi - lo) + lo
    }

    df <- data.frame(
      x = rescale(z[, 1], min_x, max_x),
      y = rescale(z[, 2], min_y, max_y)
    )
  } else if (type == "grid") {
    df <- expand.grid(
      x = seq(min_x, max_x, length.out = floor(sqrt(n_samples))),
      y = seq(min_y, max_y, length.out = floor(sqrt(n_samples)))
    )
    colnames(df) <- c("x", "y")
  }
  bnd <- classify_boundary(df, coord)
  df$class <- bnd$preds
  if (gap > 0) {
    df <- df[abs(bnd$advantage) >= gap, , drop = FALSE]
    rownames(df) <- NULL
  }
  return(df)
}

#' Add noise variables to create high-dimensional data
#'
#' This function generates samples from a uniform distribution to be
#' used as noise variables. This can be used to assess the effect of
#' high-dimensions on a model fit, and explainers.
#'
#' @param data A matrix or data frame with three columns (x, y, class).
#' @param n_vars Integer; number of additional variables to generate.
#' @param seed Integer; Random seed used to generate the noise variables.
#'   Default `NULL` uses the current random state.
#' @param lims Numeric vector of length 2 giving the range the noise variables
#'   are drawn from. Defaults to the combined range of `x` and `y`; supply this
#'   when `x` and `y` are on very different scales.
#'
#' @return A data frame with `n_vars + 3` columns: the original `x`, `y` and
#'   `class` columns, plus `n_vars` noise columns `noise1`, `noise2`, ...
#'   inserted before `class`, e.g. for `n_vars = 2`: `x`, `y`, `noise1`,
#'   `noise2`, `class`. Column names from `data` are preserved, so the result
#'   can be passed straight to [trim_shape()] or [classify_boundary()].
#'
#' @examples
#'
#' coords <- matrix(c(0.2, 0.3,
#'                    0.4, 0.5,
#'                    0.6, 0.7), ncol = 2, byrow = TRUE)
#'
#' df <- create_data(coord = coords, n_samples = 500, seed = 717)
#'
#' df <- add_noise_vars(df, 2)
#' head(df)
#'
#' @export
add_noise_vars <- function(data, n_vars = 2, seed = NULL, lims = NULL) {
  if (!all(c("x", "y", "class") %in% colnames(data))) {
    stop("'data' must contain columns named 'x', 'y' and 'class'")
  }
  if (
    !is.numeric(n_vars) || length(n_vars) != 1 || is.na(n_vars) ||
      !is.finite(n_vars) || n_vars < 0 || n_vars != round(n_vars)
  ) {
    stop("'n_vars' must be a single non-negative integer.")
  }

  data <- as.data.frame(data)
  n <- nrow(data)

  if (is.null(lims)) {
    lims <- range(c(data$x, data$y))
  }
  if (
    !is.numeric(lims) || length(lims) != 2 || anyNA(lims) ||
      any(!is.finite(lims)) || diff(range(lims)) == 0
  ) {
    stop("'lims' must be a numeric vector of length 2 of distinct finite values.")
  }
  lims <- range(lims)

  gen_noise <- function() {
    matrix(stats::runif(n * n_vars, lims[1], lims[2]), nrow = n, ncol = n_vars)
  }
  noise <- if (is.null(seed)) gen_noise() else withr::with_seed(seed, gen_noise())

  df <- data.frame(data[, c("x", "y")], check.names = FALSE)
  if (n_vars > 0) {
    noise_df <- as.data.frame(noise, optional = TRUE)
    names(noise_df) <- paste0("noise", seq_len(n_vars))
    df <- data.frame(df, noise_df, check.names = FALSE)
  }
  df$class <- data$class
  return(df)
}

#' Trim data to have correlated predictors
#'
#' @description
#' This function removes points outside of an elliptical region, so that `x`
#' and `y` are correlated by approximately `r`.
#'
#' @param data A matrix or data frame with columns named `x` and `y` (and
#'   optionally `class`).
#' @param r Numeric; Correlation defining the shape of the ellipse, between
#'   -0.9 and 0.9 inclusive; default 0.6.
#' @param cutoff Numeric; Squared Mahalanobis distance threshold. Rows closer
#'   than `cutoff` to the centre are kept. The default `4` keeps about 86% of
#'   bivariate normal data (chi-square with 2 degrees of freedom).
#'
#' @return The rows of `data` that fall inside the elliptical region, with the
#'   same columns and the original row names. Rows with missing or non-finite
#'   `x` or `y` are removed.
#'
#' @examples
#'
#' coords <- matrix(c(0.2, 0.3,
#'                    0.4, 0.5,
#'                    0.6, 0.7), ncol = 2, byrow = TRUE)
#'
#' df <- create_data(coord = coords, n_samples = 500, seed = 717)
#'
#' df <- trim_shape(df)
#' plot(df$x, df$y, col=ifelse(df$class == "Above", "red", "yellow"))
#'
#' @export
trim_shape <- function(data, r = 0.6, cutoff = 4) {
  if (!all(c("x", "y") %in% colnames(data))) {
    stop("'data' must contain columns named 'x' and 'y'")
  }

  if (!is.numeric(r) || length(r) != 1 || is.na(r) || abs(r) > 0.9) {
    stop("Correlation (r) needs to be between -0.9 and 0.9.")
  }

  if (
    !is.numeric(cutoff) || length(cutoff) != 1 || is.na(cutoff) ||
      !is.finite(cutoff) || cutoff <= 0
  ) {
    stop("'cutoff' must be a single positive number.")
  }

  data <- as.data.frame(data)

  # Missing values would propagate into the standardised coordinates
  data <- data[is.finite(data$x) & is.finite(data$y), , drop = FALSE]
  if (nrow(data) < 2) {
    stop("'data' must contain at least two rows with finite 'x' and 'y' values")
  }

  # Data needs to be standardized to make this work
  sd_x <- stats::sd(data$x)
  sd_y <- stats::sd(data$y)
  if (!is.finite(sd_x) || sd_x == 0 || !is.finite(sd_y) || sd_y == 0) {
    stop("'data' must have non-zero variance in both 'x' and 'y'")
  }
  df <- cbind(
    x = (data$x - mean(data$x)) / sd_x,
    y = (data$y - mean(data$y)) / sd_y
  )

  # Compute mahalanobis distance
  vc <- matrix(c(1, r, r, 1), byrow = TRUE, ncol = 2)
  dst <- stats::mahalanobis(df, c(0, 0), vc)

  data[dst < cutoff, , drop = FALSE]
}
