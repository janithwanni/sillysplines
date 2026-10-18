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
#'   `gap` are removed.
#' @param r Numeric; Correlation for generating normal sample, between (-0.9, 0.9), default 0.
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
#' @importFrom jsonlite fromJSON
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

  # Load coordinates from file or object
  if (!is.null(coord_filepath)) {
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

  if (
    !is.numeric(n_samples) || length(n_samples) != 1 ||
      is.na(n_samples) || n_samples < 0
  ) {
    stop("'n_samples' must be a single non-negative number.")
  }

  if (gap < 0 || gap > 0.2) {
    stop(
      "Assuming the data is scaled between -1, 1, the gap at the boundary should be between 0 and 0.2."
    )
  }

  if (abs(r) > 0.9) {
    stop("Correlation (r) needs to be between -0.9 and 0.9.")
  }

  if (is.null(xlim)) xlim <- range(coord[, 1])
  if (is.null(ylim)) ylim <- range(coord[, 2])
  if (length(xlim) != 2 || length(ylim) != 2) {
    stop("'xlim' and 'ylim' must be numeric vectors of length 2.")
  }
  if (diff(range(xlim)) == 0 || diff(range(ylim)) == 0) {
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
    x <- withr::with_seed(seed, matrix(rnorm(n_samples * 2), ncol = 2))
    vc <- matrix(c(1, r, r, 1), byrow = TRUE, ncol = 2)
    ev <- eigen(vc)
    vcsqrt <- diag(sqrt(ev$values)) %*% t(ev$vectors)
    x <- x %*% vcsqrt
    df <- data.frame(
      x = (x[, 1] - min(x[, 1])) / (max(x[, 1]) - min(x[, 1])),
      y = (x[, 2] - min(x[, 2])) / (max(x[, 2]) - min(x[, 2]))
    )
    df <- data.frame(
      x = (df[, 1] * (max_x - min_x) + min_x),
      y = (df[, 2] * (max_y - min_y) + min_y)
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
#'
#' @return A data frame with three+n_vars columns. The noise variables come
#'   first, followed by the original x and y, e.g. for `n_vars = 2`:
#'   \describe{
#'     \item{x1}{Random uniform coordinate}
#'     \item{x2}{Random uniform coordinate}
#'     \item{x3}{From the original data x}
#'     \item{x4}{From the original data y}
#'     \item{class}{Binary class label ("Above" or "Below")}
#'   }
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
add_noise_vars <- function(data, n_vars = 2, seed = NULL) {
  if (!all(c("x", "y", "class") %in% colnames(data))) {
    stop("'data' must contain columns named 'x', 'y' and 'class'")
  }
  if (
    !is.numeric(n_vars) || length(n_vars) != 1 ||
      is.na(n_vars) || n_vars < 0 || n_vars != round(n_vars)
  ) {
    stop("'n_vars' must be a single non-negative integer.")
  }

  data <- as.data.frame(data)
  n <- nrow(data)
  lims <- range(c(data$x, data$y))
  gen_noise <- function() {
    matrix(stats::runif(n * n_vars, lims[1], lims[2]), nrow = n, ncol = n_vars)
  }
  noise <- if (is.null(seed)) gen_noise() else withr::with_seed(seed, gen_noise())

  df <- data.frame(noise, data$x, data$y, data$class)
  colnames(df) <- c(paste0("x", seq_len(n_vars + 2)), "class")
  return(df)
}

#' Trim data to be have correlated predictors
#'
#' This function removes points outside of a elliptical region
#'
#' @param data A matrix or data frame with three columns (x, y, class).
#' @param r Numeric; Correlation defining the shape, between -0.9 and 0.9; default 0.6
#'
#' @return The rows of `data` that fall inside the elliptical region, with
#'   the same columns:
#'   \describe{
#'     \item{x}{x-coordinate}
#'     \item{y}{y-coordinate}
#'     \item{class}{Binary class label ("Above" or "Below")}
#'   }
#'
#' @importFrom stats mahalanobis
#' @importFrom stats rnorm
#' @importFrom stats sd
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
trim_shape <- function(data, r = 0.6) {
  if (!all(c("x", "y") %in% colnames(data))) {
    stop("'data' must contain columns named 'x' and 'y'")
  }

  if (abs(r) > 0.9) {
    stop("Correlation (r) needs to be between -0.9 and 0.9.")
  }

  # Data needs to be standardized to make this work
  f_std <- function(x) (x - mean(x)) / (sd(x)) # assumes no missings!
  df <- cbind(f_std(data[, "x"]), f_std(data[, "y"]))
  # Compute mahalanobis distance
  vc <- matrix(c(1, r, r, 1), byrow = TRUE, ncol = 2)
  dst <- mahalanobis(df, c(0, 0), vc)

  data <- data[dst < 4, , drop = FALSE]
  return(data)
}
