# Changelog

## sillysplines 1.1.0

### Breaking changes

- [`add_noise_vars()`](https://janithwanni.github.io/sillysplines/reference/add_noise_vars.md)
  keeps the original `x` and `y` column names and adds `noise1`,
  `noise2`, … before `class`, so its output can be passed to
  [`trim_shape()`](https://janithwanni.github.io/sillysplines/reference/trim_shape.md)
  and
  [`classify_boundary()`](https://janithwanni.github.io/sillysplines/reference/classify_boundary.md).
  Previously the noise came first and every column was renamed `x1`,
  `x2`, …
- The legacy, globally named Shiny inputs `svelte_data` and
  `app-primary-svelte_data` are now opt-in via
  `sillysplines(legacyInputs = TRUE)`; the widget-specific
  `<outputId>_coords` input is unchanged
- [`classify_boundary()`](https://janithwanni.github.io/sillysplines/reference/classify_boundary.md)
  and
  [`create_data()`](https://janithwanni.github.io/sillysplines/reference/create_data.md)
  now validate their inputs and raise an error where they previously
  failed obscurely or silently returned wrong results (details below)

### Widget

- Widget now works in Shiny and with several widgets on one page; each
  widget sends its boundary to `input$<outputId>_coords`
- Fixed drawing bugs: clicking near the line no longer corrupts the
  spline, points can no longer be dragged past their neighbours, and
  touch input works
- Shading outside the first/last point now matches how
  [`create_data()`](https://janithwanni.github.io/sillysplines/reference/create_data.md)
  extends the boundary
- The widget no longer ships global CSS: links and buttons on the host
  Shiny/Quarto/R Markdown page are left untouched
- The widget fills the height given to
  [`sillysplines()`](https://janithwanni.github.io/sillysplines/reference/sillysplines.md)/[`sillysplinesOutput()`](https://janithwanni.github.io/sillysplines/reference/sillysplines-shiny.md)
  instead of overflowing it, no longer crashes when the SVG has no
  layout (hidden tab, collapsed panel), and keeps neighbouring points
  apart while dragging
- The canvas is focusable and the arrow keys move the selected point
  (hold Shift for larger steps)
- Removed the leftover development page `inst/htmlwidgets/index.html`
  and updated the htmlwidget dependency version to match the package

### Data generation

- [`create_data()`](https://janithwanni.github.io/sillysplines/reference/create_data.md)
  gains `xlim` and `ylim` to set the sampling region, and gives a clear
  error for an unknown `type`, a negative `gap`, or a flat boundary with
  no `ylim`
- [`create_data()`](https://janithwanni.github.io/sillysplines/reference/create_data.md)
  validates `n_samples` (single non-negative integer), `gap`, `r`,
  `xlim`/`ylim` and the coordinates themselves: non-numeric, missing or
  infinite coordinates are rejected, reversed `xlim`/`ylim` are
  normalised, and a boundary with duplicate x-coordinates is an error
- [`create_data()`](https://janithwanni.github.io/sillysplines/reference/create_data.md)
  no longer returns an empty data frame when `gap` removes no points
- `create_data(type = "normal")` now respects `seed`
- `create_data(type = "normal", n_samples = 1)` returns a finite point
  instead of `NaN`
- `create_data(n_samples = 0)` returns a zero-row data frame whose
  `class` column is character
- [`add_noise_vars()`](https://janithwanni.github.io/sillysplines/reference/add_noise_vars.md)
  now works for `n_vars` of 0 or 1 and gains `seed` and `lims` arguments
  (`lims` sets the range the noise is drawn from)
- [`trim_shape()`](https://janithwanni.github.io/sillysplines/reference/trim_shape.md)
  gains a `cutoff` argument (previously hard-coded to 4), drops rows
  with missing coordinates instead of returning all-`NA` rows, and
  errors on constant columns
- [`classify_boundary()`](https://janithwanni.github.io/sillysplines/reference/classify_boundary.md)
  now accepts a matrix for `data`
- [`classify_boundary()`](https://janithwanni.github.io/sillysplines/reference/classify_boundary.md)
  now validates its inputs: `boundary_coord` must be a numeric
  matrix/data frame with at least two points and distinct x-coordinates
  (a vertical boundary is not representable), `classes` must be a
  length-2 character vector, and `data$x`/`data$y` must be numeric.
  Missing or non-finite boundary points now raise an error rather than
  being silently dropped, and `preds` is always a character vector (also
  for empty input)

### Documentation

- Added a vignette,
  [`vignette("sillysplines")`](https://janithwanni.github.io/sillysplines/articles/sillysplines.md),
  covering the widget workflow, the boundary model, the data-generation
  and post-processing functions, Shiny integration, and the behaviour
  changes listed here
- [`renderSillysplines()`](https://janithwanni.github.io/sillysplines/reference/sillysplines-shiny.md)
  return value is now documented (the `@return` tag was malformed),
  [`sillysplines()`](https://janithwanni.github.io/sillysplines/reference/sillysplines.md)
  imports `createWidget` explicitly, and the descriptions of
  [`add_noise_vars()`](https://janithwanni.github.io/sillysplines/reference/add_noise_vars.md)/[`trim_shape()`](https://janithwanni.github.io/sillysplines/reference/trim_shape.md),
  the return values, the boundary interpolation requirements and how the
  boundary is extended beyond its endpoints were corrected

## sillysplines 1.0.1

CRAN release: 2026-07-24

- Added the capacity to make a gap between groups
- Added a function to generate additional noise variables
- Added a function to make predictors correlated
- Added normal sampling as an alternative to uniform and gridded

## sillysplines 1.0.0

- Initial CRAN submission.
