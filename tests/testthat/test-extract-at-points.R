# extract_at_points() must be the access function's `points` and nothing more,
# so these check which function is called, with what, and that its result comes
# back untouched. How points are fetched and matched is test-points.R's job.

stations <- data.frame(lon = c(-69.5, -67.2), lat = c(43.1, 42.4),
                       date = as.Date(c("2010-06-15", "2010-08-02")))

test_that("each source name calls its own access function, arguments intact", {
  spy <- function(name) function(...) list(called = name, args = list(...))
  local_mocked_bindings(
    accessCopernicus = spy("accessCopernicus"), accessFVCOM = spy("accessFVCOM"),
    accessHYCOM = spy("accessHYCOM"), accessCEFI = spy("accessCEFI"),
    accessCCMP = spy("accessCCMP"), accessERDDAP = spy("accessERDDAP"),
    accessOBDAAC = spy("accessOBDAAC"))

  for (fn in c("accessCopernicus", "accessFVCOM", "accessHYCOM", "accessCEFI",
               "accessCCMP", "accessERDDAP", "accessOBDAAC")) {
    short <- sub("^access", "", fn)
    for (source in c(short, tolower(short))) {
      out <- extract_at_points(stations, source, vars = "SST", tile = Inf)
      expect_identical(out$called, fn)
      expect_identical(out$args,
                       list(vars = "SST", points = stations, tile = Inf))
    }
  }
})

test_that("a real access function takes the call as a points call", {
  # Refused before any server is contacted, by the check only a points call
  # reaches.
  expect_error(
    extract_at_points(stations, "hycom", vars = "BOTT",
                      bounding_box = list(xmin = -70, xmax = -67, ymin = 42,
                                          ymax = 44)),
    "cannot be given with it")
})

test_that("missing or unknown inputs are refused by name", {
  expect_error(extract_at_points(source = "hycom", vars = "BOTT"),
               "`points` is required")
  expect_error(extract_at_points(NULL, "hycom", vars = "BOTT"),
               "`points` is required")
  expect_error(extract_at_points(stations, vars = "BOTT"),
               "`source` is required")
  expect_error(extract_at_points(stations, "hycom"), "`vars` is required")
  expect_error(extract_at_points(stations, "obis", vars = "SST"),
               "must be one of .*\"copernicus\"")
  expect_error(extract_at_points(stations, c("hycom", "cefi"), vars = "SST"),
               "must be one of")
})
