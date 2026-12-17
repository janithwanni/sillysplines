# Classify Points Relative to a Boundary Line

Classifies data points as being above or below a boundary defined by a
set of coordinates. The function uses piecewise linear interpolation to
determine the boundary's y-value at each x-coordinate in the data, then
classifies points based on whether they lie above or below this
boundary.

## Usage

``` r
classify_boundary(data, boundary_coord, classes = c("Above", "Below"))
```

## Arguments

- data:

  A data frame or matrix containing at least two columns named 'x' and
  'y' representing the coordinates of points to be classified.

- boundary_coord:

  A two-column numeric matrix or data frame where the first column
  contains x-coordinates and the second column contains y-coordinates
  defining the boundary line. At least two points are required and their
  x-coordinates must be distinct, because the boundary is a function of
  x (a vertical segment cannot be represented). Points do not need to be
  sorted; they are interpolated in increasing x order. Missing or
  non-finite values are not allowed.

- classes:

  A character vector of length 2 specifying the class labels. Default is
  `c("Above", "Below")`. The first element is assigned to points above
  the boundary, the second to points below.

## Value

A list with two elements, each the same length as the number of rows in
`data`:

- preds:

  Character vector of class labels for each point

- advantage:

  Numeric vector of signed vertical distances from the boundary
  (`y - boundary_y`); positive values are above the boundary

## Details

The function uses
[`stats::approxfun()`](https://rdrr.io/r/stats/approxfun.html) with
`rule = 2` for piecewise linear interpolation. This means:

- Between boundary points, linear interpolation is used

- For x-values outside the range of boundary coordinates, the boundary
  is held constant at the y-value of the nearest endpoint

Points exactly on the boundary (y == boundary_y) are classified as
"Below" (the second class). Points with a missing x or y are labelled
`NA`.

`advantage` is a *vertical* distance (`y - boundary_y`), not a
perpendicular distance. On a steep boundary the same `advantage`
therefore corresponds to a narrower horizontal band than on a shallow
one.

## See also

[`approxfun`](https://rdrr.io/r/stats/approxfun.html) for details on
interpolation

## Examples

``` r
# Create sample data
data <- data.frame(
  x = c(1, 2, 3, 4, 5),
  y = c(2, 4, 3, 5, 1)
)

# Define a simple linear boundary
boundary <- data.frame(
  x = c(1, 5),
  y = c(2, 4)
)

# Classify points
classify_boundary(data, boundary)
#> $preds
#> [1] "Below" "Above" "Below" "Above" "Below"
#> 
#> $advantage
#> [1]  0.0  1.5  0.0  1.5 -3.0
#> 

# Use custom class labels
classify_boundary(data, boundary, classes = c("High", "Low"))
#> $preds
#> [1] "Low"  "High" "Low"  "High" "Low" 
#> 
#> $advantage
#> [1]  0.0  1.5  0.0  1.5 -3.0
#> 

# Complex boundary with multiple segments
boundary_complex <- data.frame(
  x = c(1, 2, 3, 4, 5),
  y = c(1, 3, 2, 4, 3)
)
classify_boundary(data, boundary_complex)
#> $preds
#> [1] "Above" "Above" "Above" "Above" "Below"
#> 
#> $advantage
#> [1]  1  1  1  1 -2
#> 
```
