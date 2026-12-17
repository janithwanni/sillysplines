# Create a box to draw silly spline

This creates a simple htmlwidget to be used

## Usage

``` r
sillysplines(width = 640, height = 640, elementId = NULL, legacyInputs = FALSE)
```

## Arguments

- width:

  width of container in pixels

- height:

  height of container in pixels

- elementId:

  The id to be used for the container element. Ignored in Shiny, where
  the output id is used instead.

- legacyInputs:

  Logical; also send the coordinates to the legacy, globally named Shiny
  inputs `svelte_data` and `app-primary-svelte_data`. Only use this if
  existing code relies on those names: they are shared by every widget
  on the page, so with several widgets the last one to change wins. The
  default `FALSE` writes only the widget-specific input
  `<outputId>_coords`, which is the recommended interface.

## Value

Returns an `htmlWidget` to be used within an HTML document

## Examples

``` r
if (FALSE) { # interactive()
 sillysplines()
}
```
