#' Extract a source's values at points
#'
#' **Not the recommended way.** Prefer the `points` argument of the access
#' function for the source, which this calls and whose result it returns
#' unchanged:
#'
#' ```r
#' accessHYCOM(vars = "BOTT", points = stations)             # recommended
#' extract_at_points(stations, "hycom", vars = "BOTT")       # the same values
#' ```
#'
#' The access function is preferred because its help page lists the arguments
#' that source takes, says what its values are and are not good for, and is
#' named in the script that used it. Here those arguments go through `...`
#' and are not listed. This function is for code that has the points first and
#' chooses the source by name, such as a loop over several sources.
#'
#' How the points are read, how the boxes are chosen, and what is warned about
#' are described in [fetching-at-points].
#'
#' @param points <sf object or data frame> the points, with their times: see
#'   [fetching-at-points]
#' @param source <char> the source to extract from: `"copernicus"`, `"fvcom"`,
#'   `"hycom"`, `"cefi"`, `"ccmp"`, `"erddap"` or `"obdaac"`, in any case.
#'   There is no default, since the same variable name from two sources is not
#'   the same number.
#' @param vars <char> variables to extract, as named by that source
#' @param ... further arguments to the source's access function, by name, such
#'   as `frequency`, `dates`, `tile` or `buffer`
#' @return <sf object> the points, one row each in the order given, with the
#'   matched columns added
#' @seealso [fetching-at-points] for the recommended form, [matchData()] to
#'   match to a grid already fetched
#' @examples
#' \dontrun{
#' stations <- data.frame(lon = c(-69.5, -67.2), lat = c(43.1, 42.4),
#'                        date = as.Date(c("2010-06-15", "2010-08-02")))
#' extract_at_points(stations, "hycom", vars = c("BOTT", "BOTS"))
#' }
#' @export
extract_at_points <- function(points, source, vars, ...) {
  sources <- c("copernicus", "fvcom", "hycom", "cefi", "ccmp", "erddap",
               "obdaac")
  choices <- paste0("\"", sources, "\"", collapse = ", ")

  # Checked here because an access function given `points = NULL` makes an
  # ordinary fetch of a box, which is not what was asked for.
  if (missing(points) || is.null(points)) {
    stop("`points` is required: an sf object of points, or a data frame with ",
         "longitude and latitude columns.", call. = FALSE)
  }
  if (missing(source)) {
    stop("`source` is required: one of ", choices, ".", call. = FALSE)
  }
  if (!is.character(source) || length(source) != 1 ||
      !tolower(source) %in% sources) {
    stop("`source` must be one of ", choices, ".", call. = FALSE)
  }
  if (missing(vars) || is.null(vars)) {
    stop("`vars` is required: name the variables to extract at the points.",
         call. = FALSE)
  }

  fetch <- switch(tolower(source),
                  copernicus = accessCopernicus,
                  fvcom = accessFVCOM,
                  hycom = accessHYCOM,
                  cefi = accessCEFI,
                  ccmp = accessCCMP,
                  erddap = accessERDDAP,
                  obdaac = accessOBDAAC)
  fetch(vars = vars, points = points, ...)
}
