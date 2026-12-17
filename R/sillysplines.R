#' Create a box to draw silly spline
#'
#' This creates a simple htmlwidget to be used
#'
#' @param width width of container in pixels
#' @param height height of container in pixels
#' @param elementId The id to be used for the container element. Ignored in
#'   Shiny, where the output id is used instead.
#' @param legacyInputs Logical; also send the coordinates to the legacy,
#'   globally named Shiny inputs `svelte_data` and `app-primary-svelte_data`.
#'   Only use this if existing code relies on those names: they are shared by
#'   every widget on the page, so with several widgets the last one to change
#'   wins. The default `FALSE` writes only the widget-specific input
#'   `<outputId>_coords`, which is the recommended interface.
#'
#' @return Returns an `htmlWidget` to be used within an HTML document
#'
#' @importFrom htmlwidgets createWidget
#'
#' @export
#' @examplesIf interactive()
#'  sillysplines()
sillysplines <- function(
  width = 640,
  height = 640,
  elementId = NULL,
  legacyInputs = FALSE
) {
  # forward options using x
  x = list(
    props = list(
      width = width,
      height = height,
      upperRegionColor = "lightblue",
      upperRegionOpacity = 0.5,
      lowerRegionColor = "lightcoral",
      lowerRegionOpacity = 0.5,
      legacyInputs = isTRUE(legacyInputs)
    )
    # TODO: Future props to add
    # spline color, stroke-width
    # point color, radius, toAnimate, highlightColor
    # showDownload
  )

  # create widget
  htmlwidgets::createWidget(
    name = 'sillysplines',
    x,
    width = width,
    height = height,
    package = 'sillysplines',
    elementId = elementId
  )
}
