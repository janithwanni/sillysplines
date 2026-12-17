# Add noise variables to create high-dimensional data

This function generates samples from a uniform distribution to be used
as noise variables. This can be used to assess the effect of
high-dimensions on a model fit, and explainers.

## Usage

``` r
add_noise_vars(data, n_vars = 2, seed = NULL, lims = NULL)
```

## Arguments

- data:

  A matrix or data frame with three columns (x, y, class).

- n_vars:

  Integer; number of additional variables to generate.

- seed:

  Integer; Random seed used to generate the noise variables. Default
  `NULL` uses the current random state.

- lims:

  Numeric vector of length 2 giving the range the noise variables are
  drawn from. Defaults to the combined range of `x` and `y`; supply this
  when `x` and `y` are on very different scales.

## Value

A data frame with `n_vars + 3` columns: the original `x`, `y` and
`class` columns, plus `n_vars` noise columns `noise1`, `noise2`, ...
inserted before `class`, e.g. for `n_vars = 2`: `x`, `y`, `noise1`,
`noise2`, `class`. Column names from `data` are preserved, so the result
can be passed straight to
[`trim_shape()`](https://janithwanni.github.io/sillysplines/reference/trim_shape.md)
or
[`classify_boundary()`](https://janithwanni.github.io/sillysplines/reference/classify_boundary.md).

## Examples

``` r

coords <- matrix(c(0.2, 0.3,
                   0.4, 0.5,
                   0.6, 0.7), ncol = 2, byrow = TRUE)

df <- create_data(coord = coords, n_samples = 500, seed = 717)

df <- add_noise_vars(df, 2)
head(df)
#>           x         y    noise1    noise2 class
#> 1 0.5675952 0.5485005 0.2416616 0.3025888 Below
#> 2 0.4260448 0.3920975 0.6165934 0.2354880 Below
#> 3 0.4958921 0.3064470 0.5003837 0.3543644 Below
#> 4 0.3227430 0.6808239 0.2797021 0.6955940 Above
#> 5 0.3820237 0.5811095 0.2051673 0.2593534 Above
#> 6 0.2340915 0.4497553 0.4335316 0.5574318 Above
```
