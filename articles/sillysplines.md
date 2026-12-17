# Getting started with sillysplines

## What this package does

`sillysplines` generates two-dimensional classification data whose
decision boundary is a **linear spline** that you draw yourself, instead
of one implied by a formula like $`y = x^2`$ or $`x + y > 0`$. This is
useful when you want to study how a model behaves around a boundary
whose shape you control completely: how many splits a tree needs to
approximate it, how a smoother smears a sharp corner, or what happens
when the classes overlap by a known amount.

The package has two halves:

- an **HTML widget**
  ([`sillysplines()`](https://janithwanni.github.io/sillysplines/reference/sillysplines.md))
  for drawing the boundary and exporting it as JSON, and
- a set of **R functions** that turn those coordinates into a labelled
  data frame:
  [`create_data()`](https://janithwanni.github.io/sillysplines/reference/create_data.md),
  [`classify_boundary()`](https://janithwanni.github.io/sillysplines/reference/classify_boundary.md),
  [`add_noise_vars()`](https://janithwanni.github.io/sillysplines/reference/add_noise_vars.md)
  and
  [`trim_shape()`](https://janithwanni.github.io/sillysplines/reference/trim_shape.md).

``` r

library(sillysplines)
```

## Step 1: draw a boundary

[`sillysplines()`](https://janithwanni.github.io/sillysplines/reference/sillysplines.md)
opens a drawing surface. It starts from a six-point boundary; click
anywhere on the canvas to insert a point, drag the markers to move them,
and click *Download boundary* to save the coordinates as `coords.json`.

``` r

sillysplines(width = 700, height = 600)
```

The canvas is also keyboard accessible: click a marker (or tab to the
canvas), then use the arrow keys to nudge the selected point, and hold
`Shift` for larger steps. Neighbouring points stay in order while you
drag, so the spline never folds back on itself.

The exported file is a plain JSON array of `[x, y]` pairs, in canvas
pixels:

``` json
[[0, 640], [36, 440], [185, 440], [310, 280], [480, 480], [640, 0]]
```

[`create_data()`](https://janithwanni.github.io/sillysplines/reference/create_data.md)
also accepts an array of objects (`[{"x": 0, "y": 640}, ...]`) and reads
the file with
[`jsonlite::fromJSON()`](https://rdrr.io/pkg/jsonlite/man/fromJSON.html),
so either shape works. You do not need the widget at all if you already
know the coordinates; pass them directly with `coord =`.

``` r

# A boundary with three vertices: flat, then rising
coords <- matrix(
  c(
    0.0, 0.2,
    0.5, 0.2,
    1.0, 0.8
  ),
  ncol = 2, byrow = TRUE
)

dim(coords)
#> [1] 3 2
```

Coordinates must have **distinct x values**: a boundary is a function of
`x`, so a perfectly vertical segment cannot be represented
([`create_data()`](https://janithwanni.github.io/sillysplines/reference/create_data.md)
and
[`classify_boundary()`](https://janithwanni.github.io/sillysplines/reference/classify_boundary.md)
both say so explicitly rather than producing nonsense).

## Step 2: generate a dataset

[`create_data()`](https://janithwanni.github.io/sillysplines/reference/create_data.md)
samples points in the box given by `xlim`/`ylim` (by default the range
of the boundary coordinates), then labels each point by comparing it to
the spline.

``` r

df <- create_data(coord = coords, n_samples = 2000, seed = 2024)
head(df)
#>           x         y class
#> 1 0.8369425 0.4876312 Below
#> 2 0.3208675 0.7015808 Above
#> 3 0.6803633 0.3852519 Below
#> 4 0.6981731 0.4784963 Above
#> 5 0.4570092 0.3100324 Above
#> 6 0.7014203 0.6032562 Above
table(df$class)
#> 
#> Above Below 
#>  1514   486
```

``` r

plot_points(df)
plot_boundary(coords)
```

![](sillysplines_files/figure-html/plot-create-1.png)

### Sampling schemes

`type` chooses how the points are laid out:

- `"uniform"` (the default) draws `x` and `y` independently from uniform
  distributions over the sampling box,
- `"normal"` draws from a bivariate normal distribution, then min-max
  rescales each margin onto the sampling box so the result still fills
  your region. `r` sets the correlation (default `0`, allowed range
  $`-0.9`$ to $`0.9`$), and
- `"grid"` produces a regular lattice of about `n_samples` points, which
  is handy for drawing decision surfaces.

``` r

par(mfrow = c(1, 2), mar = c(4, 4, 1, 1))

normal_df <- create_data(coord = coords, n_samples = 2000, type = "normal", r = 0.7)
plot_points(normal_df)
plot_boundary(coords)
title("type = 'normal', r = 0.7")

grid_df <- create_data(coord = coords, n_samples = 900, type = "grid")
plot_points(grid_df, alpha = 0.4)
plot_boundary(coords)
title("type = 'grid'")
```

![](sillysplines_files/figure-html/types-1.png)

Every scheme is reproducible: pass `seed` to get the same data frame
back (`seed = 1835` by default, `type = "normal"` included).

### Overlapping classes: `gap`

Real data is rarely perfectly separable. `gap` removes every point whose
**vertical** distance from the boundary is smaller than `gap`, which
thins out a band along the boundary. Because a linear spline can have
steep and shallow segments, the same `gap` leaves a visibly wider band
next to a shallow segment than next to a steep one.

``` r

par(mfrow = c(1, 2), mar = c(4, 4, 1, 1))

full <- create_data(coord = coords, n_samples = 3000, seed = 77)
plot_points(full)
plot_boundary(coords)
title("gap = 0")

gapped <- create_data(coord = coords, n_samples = 3000, seed = 77, gap = 0.08)
plot_points(gapped)
plot_boundary(coords)
title("gap = 0.08")
```

![](sillysplines_files/figure-html/gap-1.png)

`gap` must be between `0` and `0.2`, which keeps the data on the same
scale as the widget’s output: the canvas is rescaled to $`[-1, 1]^2`$
when coordinates are exported.

### Changing the sampling region

By default points are sampled only where the boundary spans. Pass `xlim`
and `ylim` to sample a wider (or narrower) box; outside the x-range of
the boundary the spline is held flat at its nearest endpoint, exactly as
it is drawn in the widget.

``` r

par(mfrow = c(1, 1))

wide <- create_data(
  coord = coords, n_samples = 2000, seed = 5,
  xlim = c(0, 2), ylim = c(-0.5, 1.2)
)
plot_points(wide)
plot_boundary(coords, lty = 2)
segments(1, 0.8, 2, 0.8, lty = 2, lwd = 2)
```

![](sillysplines_files/figure-html/lims-1.png)

Reversed limits (`xlim = c(1, 0)`) are accepted and normalised. A flat
boundary needs `ylim`: if the sampling region has zero height,
[`create_data()`](https://janithwanni.github.io/sillysplines/reference/create_data.md)
stops with a message telling you so.

## Step 3: label other data

[`classify_boundary()`](https://janithwanni.github.io/sillysplines/reference/classify_boundary.md)
is the labelling rule behind
[`create_data()`](https://janithwanni.github.io/sillysplines/reference/create_data.md),
exposed so you can label new points, or compare a model’s predictions
with the truth.

It returns two vectors:

- `preds`: `"Above"` or `"Below"` (or your own `classes`), and
- `advantage`: the signed **vertical** distance from the boundary,
  positive above and negative below.

``` r

new_points <- data.frame(
  x = c(0.2, 0.2, 0.8, 0.8, 0.9),
  y = c(0.1, 0.5, 0.5, 0.9, 0.0)
)

classify_boundary(new_points, coords)
#> $preds
#> [1] "Below" "Above" "Below" "Above" "Below"
#> 
#> $advantage
#> [1] -0.10  0.30 -0.06  0.34 -0.68
```

`advantage` is handy for diagnostics: it tells you how far a point sits
from the boundary, which is a natural difficulty measure. Note that for
a steep segment it changes much faster with `x` than for a shallow one,
and points whose `x` is outside the boundary’s range are compared
against the flat extension.

A realistic use is to see how a flexible model approximates the drawn
shape:

``` r

par(mfrow = c(1, 1))

train <- create_data(coord = coords, n_samples = 1000, seed = 11)

fit <- glm(class == "Above" ~ x + y, data = train, family = binomial)
#> Warning: glm.fit: algorithm did not converge
#> Warning: glm.fit: fitted probabilities numerically 0 or 1 occurred
train$predicted <- ifelse(
  predict(fit, type = "response") > 0.5, "Above", "Below"
)

mean(train$predicted == train$class)
#> [1] 1

plot(train$x, train$y,
  pch = 19, cex = 0.45,
  col = ifelse(train$predicted == train$class,
    adjustcolor("grey30", 0.7),
    "red"
  ),
  xlab = "x", ylab = "y", las = 1
)
plot_boundary(coords)
title("A linear model cannot follow a bend (red = misclassified)")
```

![](sillysplines_files/figure-html/compare-1.png)

You can also pass a matrix of coordinates as `data`; both arguments
accept matrices and data frames with two columns, and columns must be
named `x` and `y` when the input is a data frame.

## Extra variables and correlated predictors

Real datasets are rarely two-dimensional and perfectly clean, so the
package ships two post-processing helpers.

### `add_noise_vars()`: add irrelevant columns

[`add_noise_vars()`](https://janithwanni.github.io/sillysplines/reference/add_noise_vars.md)
appends uniform noise columns (`noise1`, `noise2`, …) that carry no
information, which is how you test whether a model or an explainer copes
with high dimensions.

``` r

wide_df <- add_noise_vars(df, n_vars = 3, seed = 4)
head(wide_df)
#>           x         y      noise1     noise2    noise3 class
#> 1 0.8369425 0.4876312 0.585415404 0.56973384 0.0820068 Below
#> 2 0.3208675 0.7015808 0.009461478 0.89380972 0.9937749 Above
#> 3 0.6803633 0.3852519 0.293810675 0.95343432 0.5201638 Below
#> 4 0.6981731 0.4784963 0.277471570 0.89461905 0.5626621 Above
#> 5 0.4570092 0.3100324 0.812833714 0.08932586 0.8628649 Above
#> 6 0.7014203 0.6032562 0.260550841 0.28485740 0.7243556 Above
```

The column order is `x`, `y`, `noise1`, …, `class`, so the output can be
passed straight back into
[`trim_shape()`](https://janithwanni.github.io/sillysplines/reference/trim_shape.md)
or
[`classify_boundary()`](https://janithwanni.github.io/sillysplines/reference/classify_boundary.md).
Use `lims` to control the range the noise is drawn from; it defaults to
the combined range of `x` and `y`, which is wrong when the two are on
very different scales:

``` r

noisy <- add_noise_vars(df, n_vars = 2, seed = 4, lims = c(0, 10))
summary(noisy[c("noise1", "noise2")])
#>      noise1             noise2        
#>  Min.   :0.002159   Min.   :0.005296  
#>  1st Qu.:2.421994   1st Qu.:2.546396  
#>  Median :4.935345   Median :4.893906  
#>  Mean   :4.927511   Mean   :4.980005  
#>  3rd Qu.:7.443611   3rd Qu.:7.532314  
#>  Max.   :9.995356   Max.   :9.986113
```

### `trim_shape()`: make `x` and `y` correlated

[`trim_shape()`](https://janithwanni.github.io/sillysplines/reference/trim_shape.md)
keeps only the points inside an ellipse, which turns a square cloud into
a correlated one. `r` sets the target correlation and `cutoff` sets how
much data to keep.

``` r

par(mfrow = c(1, 2), mar = c(4, 4, 1, 1))

trimmed <- trim_shape(df, r = 0.8, cutoff = 4)

plot_points(df)
title("before")

plot_points(trimmed)
title("after trim_shape(r = 0.8, cutoff = 4)")
```

![](sillysplines_files/figure-html/trim-1.png)

``` r

round(c(before = cor(df$x, df$y), after = cor(trimmed$x, trimmed$y)), 2)
#> before  after 
#>   0.00   0.74
```

`cutoff` is a squared Mahalanobis distance, so the default `4` keeps
roughly 86% of bivariate normal data (a chi-square with two degrees of
freedom). Lower it to keep fewer points and a tighter ellipse. Rows with
missing coordinates are dropped, and a constant column is an error
rather than a silent all-`NA` result. Row names are preserved.

Because
[`add_noise_vars()`](https://janithwanni.github.io/sillysplines/reference/add_noise_vars.md)
no longer renames the columns, the two helpers compose in either order:

``` r

trim_shape(add_noise_vars(df, n_vars = 2, seed = 4), r = 0.5)[1:3, ]
#>           x         y      noise1    noise2 class
#> 1 0.8369425 0.4876312 0.585415404 0.5697338 Below
#> 2 0.3208675 0.7015808 0.009461478 0.8938097 Above
#> 3 0.6803633 0.3852519 0.293810675 0.9534343 Below
```

## Using the widget in Shiny

In Shiny the widget is created with
[`sillysplinesOutput()`](https://janithwanni.github.io/sillysplines/reference/sillysplines-shiny.md)
and
[`renderSillysplines()`](https://janithwanni.github.io/sillysplines/reference/sillysplines-shiny.md).
The drawn boundary arrives as a JSON string in
`input$<outputId>_coords`, which
[`jsonlite::fromJSON()`](https://rdrr.io/pkg/jsonlite/man/fromJSON.html)
turns into the matrix
[`create_data()`](https://janithwanni.github.io/sillysplines/reference/create_data.md)
wants:

``` r

library(shiny)
library(jsonlite)

ui <- fluidPage(
  sillysplinesOutput("boundary", height = "480px"),
  numericInput("n", "Number of points", 500, min = 1),
  plotOutput("plot")
)

server <- function(input, output, session) {
  output$boundary <- renderSillysplines(sillysplines())

  data <- reactive({
    req(input$boundary_coords)
    create_data(coord = fromJSON(input$boundary_coords), n_samples = input$n)
  })

  output$plot <- renderPlot({
    d <- data()
    plot(d$x, d$y, col = ifelse(d$class == "Above", "#3b6ea5", "#d1663a"))
  })
}

shinyApp(ui, server)
```

Each widget on a page writes to its own `<outputId>_coords` input, so
several widgets can coexist. Earlier versions of the widget *also* wrote
the coordinates to two globally named inputs, `svelte_data` and
`app-primary-svelte_data`, which meant that with more than one widget
the last one to change won. That behaviour is now opt-in:

``` r

# only if old code still reads input$svelte_data / input$app-primary-svelte_data
renderSillysplines(sillysplines(legacyInputs = TRUE))
```

## What changed in this release

This section is for users upgrading from 1.0.1. The API is additive:
existing calls keep working, but several inputs that used to be accepted
silently (with wrong results) now raise a clear error.

### Inputs are validated

| Function | Previously | Now |
|----|----|----|
| [`create_data()`](https://janithwanni.github.io/sillysplines/reference/create_data.md) | `n_samples = 2.5` produced 2 rows; `n_samples = Inf` failed deep inside [`runif()`](https://rdrr.io/r/stats/Uniform.html) | must be a single non-negative integer |
| [`create_data()`](https://janithwanni.github.io/sillysplines/reference/create_data.md) | `gap = NA` failed with `missing value where TRUE/FALSE needed`; `gap = c(0, 0.1)` with a coercion error | must be one number in `[0, 0.2]` |
| [`create_data()`](https://janithwanni.github.io/sillysplines/reference/create_data.md) | `xlim = c("a", "b")` failed with `non-numeric argument to binary operator`; reversed limits were silently flipped | numeric, finite, length 2; reversed limits normalised |
| [`create_data()`](https://janithwanni.github.io/sillysplines/reference/create_data.md) | coordinates with `NA`, `Inf` or non-numeric entries were used as-is | rejected with a message naming the problem |
| [`create_data()`](https://janithwanni.github.io/sillysplines/reference/create_data.md) | a vertical boundary (duplicate `x`) collapsed the spline with a warning | error: coordinates need distinct `x` |
| [`classify_boundary()`](https://janithwanni.github.io/sillysplines/reference/classify_boundary.md) | `boundary_coord` that was a list, had one row, or `NA` rows gave `argument is of length zero`, `need at least two non-NA values`, or silently mislabelled points | matrix/data frame with at least two finite points and distinct `x` |
| [`classify_boundary()`](https://janithwanni.github.io/sillysplines/reference/classify_boundary.md) | `classes` was not checked | must be a length-2 character vector |
| [`classify_boundary()`](https://janithwanni.github.io/sillysplines/reference/classify_boundary.md) | returned `numeric`/`logical` predictions for degenerate input | always character, `NA_character_` where no prediction is possible |

### Bugs fixed

- `create_data(type = "normal", n_samples = 1)` returned a row of `NaN`
  (min-max rescaling divided by a zero range). A one-point sample now
  sits at the centre of the sampling box.
- `create_data(n_samples = 0)` returned a zero-row data frame whose
  `class` column was logical, while non-empty results were character. It
  is now character either way, so
  [`rbind()`](https://rdrr.io/r/base/cbind.html) and comparisons behave.
- [`add_noise_vars()`](https://janithwanni.github.io/sillysplines/reference/add_noise_vars.md)
  used to rename the original `x` and `y` columns to `x3` and `x4`, so
  its output could not be passed to
  [`trim_shape()`](https://janithwanni.github.io/sillysplines/reference/trim_shape.md)
  or
  [`classify_boundary()`](https://janithwanni.github.io/sillysplines/reference/classify_boundary.md).
  It now keeps `x` and `y` and adds `noise1`, … before `class`.
- [`add_noise_vars()`](https://janithwanni.github.io/sillysplines/reference/add_noise_vars.md)
  drew the noise from `range(c(x, y))`, which is the wrong scale
  whenever `x` and `y` have different ranges. The new `lims` argument
  lets you set it explicitly.
- [`trim_shape()`](https://janithwanni.github.io/sillysplines/reference/trim_shape.md)
  returned rows of `NA` when a column was constant or when the input
  contained a missing row, and its `4` threshold was hard-coded. The
  threshold is now the `cutoff` argument, and bad input errors instead
  of producing `NA` rows.

### The widget changed

- **Styles are scoped.** The widget used to ship global `a`, `button`
  and `:root` rules, which restyled every link and button on the hosting
  page. Only the widget’s own classes are emitted now.
- **It respects the height you give it.** The canvas used to force a
  square aspect ratio, so `sillysplinesOutput(height = "400px")`
  overflowed its container; it now fills the box.
- **It survives being hidden.** Pointer maths crashed when the SVG had
  no layout (`getScreenCTM()` returned `NULL`), which happens in a
  hidden tab or a collapsed panel. Those events are now ignored.
- **It is keyboard accessible.** The canvas is focusable and the arrow
  keys move the selected point (`Shift` for 10-unit steps).
- **Drag gestures keep points apart.** When two neighbours were dragged
  to the same `x`, the exported boundary had duplicate coordinates,
  which
  [`create_data()`](https://janithwanni.github.io/sillysplines/reference/create_data.md)
  cannot use.
- **Legacy Shiny inputs are opt-in** via `legacyInputs = TRUE`, as
  described above.

### Documentation and packaging

- [`renderSillysplines()`](https://janithwanni.github.io/sillysplines/reference/sillysplines-shiny.md)’s
  return value is documented (a malformed `@return` tag had leaked a
  literal `@return` line into the `\arguments{}` section of the help
  page).
- [`sillysplines()`](https://janithwanni.github.io/sillysplines/reference/sillysplines.md)
  imports `createWidget()` explicitly, and deprecates nothing.
- The descriptions of
  [`add_noise_vars()`](https://janithwanni.github.io/sillysplines/reference/add_noise_vars.md),
  [`trim_shape()`](https://janithwanni.github.io/sillysplines/reference/trim_shape.md),
  `gap` (a vertical distance, so the band it removes depends on the
  slope) and of the boundary’s flat extension beyond its endpoints were
  corrected.
- The leftover development page `inst/htmlwidgets/index.html` was
  removed, and the htmlwidget dependency version now matches the package
  version.
- New tests cover every validation path above, and the package passes
  `R CMD check` without warnings or notes.

## Where to go next

- [`?create_data`](https://janithwanni.github.io/sillysplines/reference/create_data.md)
  for every sampling option,
- [`?classify_boundary`](https://janithwanni.github.io/sillysplines/reference/classify_boundary.md)
  for the labelling rule and `advantage`,
- [`?add_noise_vars`](https://janithwanni.github.io/sillysplines/reference/add_noise_vars.md)
  and
  [`?trim_shape`](https://janithwanni.github.io/sillysplines/reference/trim_shape.md)
  for the post-processing helpers,
- [`?sillysplines`](https://janithwanni.github.io/sillysplines/reference/sillysplines.md)
  for the widget, including `legacyInputs`.
