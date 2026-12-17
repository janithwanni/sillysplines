#' Classify Points Relative to a Boundary Line
#'
#' @description
#' Classifies data points as being above or below a boundary defined by a set
#' of coordinates. The function uses piecewise linear interpolation to determine
#' the boundary's y-value at each x-coordinate in the data, then classifies
#' points based on whether they lie above or below this boundary.
#'
#' @param data A data frame or matrix containing at least two columns named
#'   'x' and 'y' representing the coordinates of points to be classified.
#' @param boundary_coord A two-column numeric matrix or data frame where the
#'   first column contains x-coordinates and the second column contains
#'   y-coordinates defining the boundary line. At least two points are required
#'   and their x-coordinates must be distinct, because the boundary is a
#'   function of x (a vertical segment cannot be represented). Points do not
#'   need to be sorted; they are interpolated in increasing x order. Missing or
#'   non-finite values are not allowed.
#' @param classes A character vector of length 2 specifying the class labels.
#'   Default is `c("Above", "Below")`. The first element is assigned to points
#'   above the boundary, the second to points below.
#'
#' @return A list with two elements, each the same length as the number of
#'   rows in `data`:
#'   \describe{
#'     \item{preds}{Character vector of class labels for each point}
#'     \item{advantage}{Numeric vector of signed vertical distances from the
#'       boundary (`y - boundary_y`); positive values are above the boundary}
#'   }
#'
#' @details
#' The function uses `stats::approxfun()` with `rule = 2` for piecewise linear
#' interpolation. This means:
#' \itemize{
#'   \item Between boundary points, linear interpolation is used
#'   \item For x-values outside the range of boundary coordinates, the boundary
#'         is held constant at the y-value of the nearest endpoint
#' }
#'
#' Points exactly on the boundary (y == boundary_y) are classified as "Below"
#' (the second class). Points with a missing x or y are labelled `NA`.
#'
#' `advantage` is a *vertical* distance (`y - boundary_y`), not a perpendicular
#' distance. On a steep boundary the same `advantage` therefore corresponds to
#' a narrower horizontal band than on a shallow one.
#'
#' @examples
#' # Create sample data
#' data <- data.frame(
#'   x = c(1, 2, 3, 4, 5),
#'   y = c(2, 4, 3, 5, 1)
#' )
#'
#' # Define a simple linear boundary
#' boundary <- data.frame(
#'   x = c(1, 5),
#'   y = c(2, 4)
#' )
#'
#' # Classify points
#' classify_boundary(data, boundary)
#'
#' # Use custom class labels
#' classify_boundary(data, boundary, classes = c("High", "Low"))
#'
#' # Complex boundary with multiple segments
#' boundary_complex <- data.frame(
#'   x = c(1, 2, 3, 4, 5),
#'   y = c(1, 3, 2, 4, 3)
#' )
#' classify_boundary(data, boundary_complex)
#'
#' @seealso \code{\link[stats]{approxfun}} for details on interpolation
#'
#' @export
classify_boundary <- function(
  data,
  boundary_coord,
  classes = c("Above", "Below")
) {
  # Validate inputs
  if (!is.data.frame(data) && !is.matrix(data)) {
    stop("'data' must be a data frame or matrix")
  }

  if (!all(c("x", "y") %in% colnames(data))) {
    stop("'data' must contain columns named 'x' and 'y'")
  }

  if (!is.matrix(boundary_coord) && !is.data.frame(boundary_coord)) {
    stop("'boundary_coord' must have exactly 2 columns")
  }

  if (ncol(boundary_coord) != 2) {
    stop("'boundary_coord' must have exactly 2 columns")
  }

  if (!is.character(classes) || length(classes) != 2 || anyNA(classes)) {
    stop("'classes' must be a character vector of length 2")
  }

  data <- as.data.frame(data)

  if (!is.numeric(data$x) || !is.numeric(data$y)) {
    stop("'data' columns 'x' and 'y' must be numeric")
  }

  boundary_x <- boundary_coord[, 1]
  boundary_y_coord <- boundary_coord[, 2]

  if (!is.numeric(boundary_x) || !is.numeric(boundary_y_coord)) {
    stop("'boundary_coord' must be numeric")
  }

  if (anyNA(boundary_x) || anyNA(boundary_y_coord) ||
    any(!is.finite(boundary_x)) || any(!is.finite(boundary_y_coord))) {
    stop("'boundary_coord' must not contain missing or non-finite values")
  }

  if (length(boundary_x) < 2) {
    stop("'boundary_coord' must contain at least two points")
  }

  if (anyDuplicated(boundary_x)) {
    stop("'boundary_coord' x-coordinates must be distinct")
  }

  # Interpolate boundary y at each x
  # approxfun does piecewise linear interpolation
  boundary_fn <- stats::approxfun(
    x = boundary_x,
    y = boundary_y_coord,
    rule = 2 # hold the endpoint values constant beyond the boundary range
  )

  # Compute class: above the boundary == first class
  boundary_y <- boundary_fn(data$x)
  above <- data$y > boundary_y

  # Always character, even for zero-row input, and propagate NA
  preds <- rep(classes[2], length(above))
  preds[!is.na(above) & above] <- classes[1]
  preds[is.na(above)] <- NA_character_

  advantage <- data$y - boundary_y

  return(list(preds = preds, advantage = advantage))
}

