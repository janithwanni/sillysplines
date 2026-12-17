# Trim data to have correlated predictors

This function removes points outside of an elliptical region, so that
`x` and `y` are correlated by approximately `r`.

## Usage

``` r
trim_shape(data, r = 0.6, cutoff = 4)
```

## Arguments

- data:

  A matrix or data frame with columns named `x` and `y` (and optionally
  `class`).

- r:

  Numeric; Correlation defining the shape of the ellipse, between -0.9
  and 0.9 inclusive; default 0.6.

- cutoff:

  Numeric; Squared Mahalanobis distance threshold. Rows closer than
  `cutoff` to the centre are kept. The default `4` keeps about 86% of
  bivariate normal data (chi-square with 2 degrees of freedom).

## Value

The rows of `data` that fall inside the elliptical region, with the same
columns and the original row names. Rows with missing or non-finite `x`
or `y` are removed.

## Examples

``` r

coords <- matrix(c(0.2, 0.3,
                   0.4, 0.5,
                   0.6, 0.7), ncol = 2, byrow = TRUE)

df <- create_data(coord = coords, n_samples = 500, seed = 717)

df <- trim_shape(df)
plot(df$x, df$y, col=ifelse(df$class == "Above", "red", "yellow"))

```
