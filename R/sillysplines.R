#' Create a box to draw silly spline
#'
#' This creates a simple htmlwidget to be used
#'
#' @param width width of container in pixels
#' @param height height of container in pixels
#' @param elementId The id to be used for the container element. Ignored in
#'   Shiny, where the output id is used instead.
#'
#' @return Returns an `htmlWidget` to be used within an HTML document
#'
#' @import htmlwidgets
#'
#' @export
#' @examplesIf interactive()
#'  sillysplines()
sillysplines <- function(
  width = 640,
  height = 640,
  elementId = NULL
) {
  # forward options using x
  x = list(
    props = list(
      width = width,
      height = height,
      upperRegionColor = "lightblue",
      upperRegionOpacity = 0.5,
      lowerRegionColor = "lightcoral",
      lowerRegionOpacity = 0.5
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
