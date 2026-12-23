# OBIS is reached over HTTPS, so the network tests are opt-in (see
# helper-network.R). Everything else here runs offline: argument checks, the
# request that is built, the parsing of responses, the paging, and the time
# columns, which are where a wrong answer would pass unnoticed.

bb <- list(xmin = -70, xmax = -66, ymin = 41, ymax = 44)

# A page of results as jsonlite returns it from the OBIS API.
fake_results <- function(ids, start = "2010-06-14", end = start,
                         event = start, flags = NULL) {
  ms <- function(d) as.numeric(as.POSIXct(as.Date(d), tz = "UTC")) * 1000
  n <- length(ids)
  out <- data.frame(id = ids, scientificName = "Calanus finmarchicus",
                    aphiaID = 104464L, eventDate = rep(event, length.out = n),
                    date_start = ms(rep(start, length.out = n)),
                    date_end = ms(rep(end, length.out = n)),
                    decimalLongitude = -68, decimalLatitude = 42,
                    absence = FALSE, stringsAsFactors = FALSE)
  out$flags <- if (is.null(flags)) rep(list(character()), n) else flags
  out
}

fake_entry <- function(results) {
  records <- obis_records_frame(results, obis_default_fields())
  list(records = records, total = nrow(records), query = "test",
       retrieved = Sys.time())
}

test_that("taxa are checked before anything is requested", {
  skip_if_not_installed("jsonlite")
  expect_error(accessOBIS(character(), years = 2010, months = 1,
                          bounding_box = bb), "`taxa` is empty")
  expect_error(accessOBIS(c(104464, 1.5), years = 2010, months = 1,
                          bounding_box = bb), "positive whole number")
  expect_error(accessOBIS(c("Calanus", ""), years = 2010, months = 1,
                          bounding_box = bb), "empty or missing name")
  expect_error(accessOBIS(TRUE, years = 2010, months = 1, bounding_box = bb),
               "scientific names")
  expect_equal(obis_check_taxa(c(" Calanus ", "Calanus")), list("Calanus"))
  expect_equal(obis_check_taxa(c(104464, 104464)), list(104464L))
})

test_that("the time arguments follow the other access functions", {
  skip_if_not_installed("jsonlite")
  expect_error(accessOBIS("Calanus", years = 2010, months = 1,
                          dates = "2010-01-01", bounding_box = bb),
               "already names which days")
  expect_error(accessOBIS("Calanus", years = 2010, bounding_box = bb),
               "are required")
  expect_error(accessOBIS("Calanus", dates = "2099-06-15", bounding_box = bb),
               "have not happened yet")
  expect_error(accessOBIS("Calanus", years = 2010, months = 1, bounding_box = bb,
                          absences = NA), "TRUE or FALSE")
})

test_that("the bounding box becomes a closed WKT polygon in degrees", {
  expect_equal(obis_wkt(bb), "POLYGON((-70 41,-66 41,-66 44,-70 44,-70 41))")
  expect_equal(obis_wkt(list(xmin = -69.25, xmax = -68.5, ymin = 43.125,
                             ymax = 43.5)),
               "POLYGON((-69.25 43.125,-68.5 43.125,-68.5 43.5,-69.25 43.5,-69.25 43.125))")

  # A projected sf object is put in WGS84 first, not read as degrees.
  box <- sf::st_as_sfc(sf::st_bbox(c(xmin = -70, xmax = -66, ymin = 41,
                                     ymax = 44), crs = sf::st_crs(4326)))
  projected <- sf::st_transform(box, 32619)
  wkt <- obis_wkt(projected)
  coords <- as.numeric(unlist(regmatches(wkt, gregexpr("-?[0-9.]+", wkt))))
  expect_true(all(abs(coords) <= 180))

  expect_error(obis_wkt(list(xmin = -70, xmax = -66, ymin = 41)),
               "missing: ymax")
  expect_error(obis_wkt(list(xmin = 170, xmax = -170, ymin = 41, ymax = 44)),
               "antimeridian")
  expect_error(obis_wkt(list(xmin = -70, xmax = -66, ymin = 44, ymax = 41)),
               "ymin >= ymax")
  expect_error(obis_wkt(list(xmin = 500000, xmax = 600000, ymin = 41,
                             ymax = 44)), "must be in degrees")
})

test_that("requested days are grouped into contiguous periods", {
  days <- as.Date(c("2010-01-01", "2010-01-02", "2010-01-03", "2010-01-10",
                    "2010-03-01"))
  periods <- obis_periods(days)
  expect_equal(periods$start, as.Date(c("2010-01-01", "2010-01-10",
                                        "2010-03-01")))
  expect_equal(periods$end, as.Date(c("2010-01-03", "2010-01-10",
                                      "2010-03-01")))

  # Whole months that follow one another are one period.
  june_to_august <- seq(as.Date("2010-06-01"), as.Date("2010-08-31"), by = "day")
  expect_equal(nrow(obis_periods(june_to_august)), 1)
})

test_that("the request names the taxon, box, period and page", {
  wkt <- obis_wkt(bb)
  url <- obis_query_url("Calanus finmarchicus", as.Date("2010-06-01"),
                        as.Date("2010-06-30"), wkt, c("id", "eventDate"),
                        absences = FALSE)
  expect_match(url, "^https://api.obis.org/v3/occurrence\\?")
  expect_match(url, "scientificname=Calanus%20finmarchicus", fixed = TRUE)
  expect_match(url, "startdate=2010-06-01&enddate=2010-06-30", fixed = TRUE)
  expect_match(url, "geometry=POLYGON%28%28-70%2041", fixed = TRUE)
  expect_match(url, "fields=id,eventDate", fixed = TRUE)
  expect_false(grepl("absence", url))
  expect_false(grepl("after=", url))

  url <- obis_query_url(104464L, as.Date("2010-06-01"), as.Date("2010-06-30"),
                        wkt, "id", absences = TRUE, after = "abc")
  expect_match(url, "taxonid=104464", fixed = TRUE)
  expect_match(url, "absence=include", fixed = TRUE)
  expect_match(url, "after=abc", fixed = TRUE)
})

test_that("an error in the body of a response is raised, not read as empty", {
  skip_if_not_installed("jsonlite")
  unknown <- tryCatch(
    obis_parse_response('{"total":0,"results":[],"error":"NAME_NOT_FOUND"}',
                        "u", "Calanus finmarchicuss"),
    error = function(e) e)
  expect_s3_class(unknown, "obis_name_not_found")
  expect_match(conditionMessage(unknown), "does not recognise 'Calanus finmarchicuss'")

  expect_error(obis_parse_response('{"total":0,"results":[],"error":"boom"}',
                                   "u"), "OBIS reported an error: boom")
  expect_error(obis_parse_response("<html>", "u"), "not JSON")
  expect_error(obis_parse_response('{"results":[]}', "u"), "without `total`")

  ok <- obis_parse_response('{"total":0,"results":[]}', "u")
  expect_equal(ok$total, 0)
})

test_that("every page has the same columns and types, whatever it held", {
  frame <- obis_records_frame(
    fake_results(c("a", "b"), flags = list(character(), c("on_land", "depth"))),
    obis_default_fields())
  expect_equal(names(frame), obis_default_fields())
  expect_type(frame$depth, "double")
  expect_type(frame$absence, "logical")
  expect_type(frame$individualCount, "character")
  expect_equal(frame$flags, c(NA, "on_land,depth"))
  expect_true(all(is.na(frame$license)))

  empty <- obis_records_frame(list(), obis_default_fields())
  expect_equal(nrow(empty), 0)
  expect_equal(names(empty), obis_default_fields())
})

test_that("pages are followed with `after` until the total is reached", {
  pages <- list(fake_results(c("a", "b")), fake_results(c("c", "d")),
                fake_results("e"))
  requested <- character()
  local_mocked_bindings(obis_get_json = function(url, taxon = NULL) {
    requested <<- c(requested, url)
    list(total = 5, results = pages[[length(requested)]])
  })
  got <- obis_fetch_period("Calanus", as.Date("2010-06-01"),
                           as.Date("2010-06-30"), obis_wkt(bb),
                           obis_default_fields(), FALSE, page_size = 2L)
  expect_equal(got$records$id, c("a", "b", "c", "d", "e"))
  expect_equal(length(requested), 3)
  expect_false(grepl("after=", requested[1]))
  expect_match(requested[2], "after=b", fixed = TRUE)
  expect_match(requested[3], "after=d", fixed = TRUE)
})

test_that("a shortfall against the reported total is an error", {
  local_mocked_bindings(obis_get_json = function(url, taxon = NULL) {
    if (grepl("after=", url)) list(total = 5, results = list()) else
      list(total = 5, results = fake_results(c("a", "b")))
  })
  expect_error(obis_fetch_period("Calanus", as.Date("2010-06-01"),
                                 as.Date("2010-06-30"), obis_wkt(bb),
                                 obis_default_fields(), FALSE, page_size = 2L),
               "reported 5 records but 2 were received")
})

test_that("an instant is read in UTC only when it states its zone", {
  x <- c("2010-06-14T12:00:00Z", "2010-06-14 01:59:00+01",
         "2010-06-14T12:00+0530", "2010-06-14T20:00:00.000-05:00",
         "2010-06-14T12:00:00", "2010-06-14", "2010-06",
         "2010-06-14T12:00:00Z/2010-06-14T13:00:00Z", NA)
  parsed <- obis_parse_instant(x)
  hours <- as.integer(format(parsed$utc, "%H", tz = "UTC"))
  expect_equal(hours[1:4], c(12L, 0L, 6L, 1L))
  # The -05:00 evening falls on the next UTC day.
  expect_equal(as.Date(parsed$utc[4], tz = "UTC"), as.Date("2010-06-15"))
  expect_equal(parsed$local[4], as.Date("2010-06-14"))
  expect_true(all(is.na(parsed$utc[5:9])))
})

test_that("time columns are filled only to the precision a record has", {
  results <- rbind(
    fake_results("day", "2010-06-14"),
    fake_results("month", "2010-06-01", "2010-06-30", event = "2010-06"),
    fake_results("year", "2010-01-01", "2010-12-31", event = "2010"),
    fake_results("range", "2009-12-31", "2010-01-01",
                 event = "2009-12-31/2010-01-01"),
    fake_results("hour", "2010-06-14", event = "2010-06-14T00:30:00+02"))
  out <- obis_time_columns(obis_records_frame(results, obis_default_fields()))

  expect_equal(out$date_precision, c("day", "month", "year", "range", "hour"))
  expect_equal(out$YEAR, c(2010L, 2010L, 2010L, NA, 2010L))
  expect_equal(out$MONTH, c(6L, 6L, NA, NA, 6L))
  # The last is 22:30 UTC on the 13th, so its UTC day is the 13th.
  expect_equal(out$DAY, c(14L, NA, NA, NA, 13L))
  expect_equal(out$HOUR, c(NA, NA, NA, NA, 22L))
  expect_s3_class(out$date_start, "Date")
})

test_that("records reaching outside the period are removed, and counted", {
  entries <- list(fake_entry(rbind(
    fake_results("in", "2010-06-14"),
    fake_results("whole-year", "2010-01-01", "2010-12-31", event = "2010"))))
  work <- data.frame(taxon = 1, period = 1)
  periods <- data.frame(start = as.Date("2010-06-01"),
                        end = as.Date("2010-06-30"))

  expect_message(out <- obis_assemble(entries, work, list("Calanus"), periods),
                 "1 record\\(s\\) OBIS returned are dated by a range")
  expect_equal(out$id, "in")
  expect_s3_class(out, "sf")
  expect_equal(sf::st_crs(out), sf::st_crs(4326))
  expect_equal(source_of(out), "obis:v3")
  expect_true(all(time_columns() %in% names(out)))
  expect_equal(out$taxon_requested, "Calanus")
})

test_that("nothing found is reported by name, and is an error only if total", {
  periods <- data.frame(start = as.Date("2010-06-01"),
                        end = as.Date("2010-06-30"))
  empty <- fake_entry(list())
  full <- fake_entry(fake_results("a"))

  expect_error(obis_assemble(list(empty), data.frame(taxon = 1, period = 1),
                             list("Nothing here"), periods),
               "no records of 'Nothing here'.*not a failed download")

  expect_warning(
    out <- obis_assemble(list(full, empty),
                         data.frame(taxon = 1:2, period = 1),
                         list("Calanus", 999L), periods),
    "no records of AphiaID 999")
  expect_equal(nrow(out), 1)
})

test_that("a record matched through two taxa is returned once", {
  periods <- data.frame(start = as.Date("2010-06-01"),
                        end = as.Date("2010-06-30"))
  genus <- fake_entry(fake_results(c("a", "b")))
  species <- fake_entry(fake_results("a"))
  expect_message(
    out <- obis_assemble(list(genus, species),
                         data.frame(taxon = 1:2, period = 1),
                         list("Calanus", "Calanus finmarchicus"), periods),
    "matched more than one requested taxon")
  expect_equal(sort(out$id), c("a", "b"))
  expect_equal(out$taxon_requested[out$id == "a"],
               "Calanus; Calanus finmarchicus")
})

test_that("a failed request stops the call and caches what succeeded", {
  skip_if_not_installed("jsonlite")
  withr::local_options(datamatch.cache = withr::local_tempdir())
  calls <- 0
  local_mocked_bindings(obis_fetch_period = function(taxon, start, end, ...) {
    calls <<- calls + 1
    if (format(start, "%Y") == "2011") stop("HTTP status was '503'")
    fake_entry(fake_results("a", format(start)))
  })

  expect_error(accessOBIS("Calanus", dates = c("2010-06-14", "2011-06-14"),
                          bounding_box = bb),
               "1 OBIS request\\(s\\) failed.*No partial result")
  expect_equal(calls, 2)

  # Re-running asks again only for the period that failed.
  expect_error(accessOBIS("Calanus", dates = c("2010-06-14", "2011-06-14"),
                          bounding_box = bb), "failed")
  expect_equal(calls, 3)
})

test_that("an unknown name stops at once rather than per period", {
  skip_if_not_installed("jsonlite")
  withr::local_options(datamatch.cache = withr::local_tempdir())
  local_mocked_bindings(obis_get_json = function(url, taxon = NULL) {
    obis_parse_response('{"total":0,"results":[],"error":"NAME_NOT_FOUND"}',
                        url, taxon)
  })
  expect_error(accessOBIS("Calanus finmarchicuss",
                          dates = c("2010-06-14", "2011-06-14"),
                          bounding_box = bb),
               "does not recognise 'Calanus finmarchicuss'")
})

test_that("a cached call builds the same object without the network", {
  skip_if_not_installed("jsonlite")
  withr::local_options(datamatch.cache = withr::local_tempdir())
  local_mocked_bindings(obis_fetch_period = function(taxon, start, end, ...) {
    fake_entry(fake_results(c("a", "b"), format(start)))
  })
  first <- accessOBIS("Calanus", dates = "2010-06-14", bounding_box = bb)

  local_mocked_bindings(obis_fetch_period = function(...) {
    stop("the cache should have answered")
  })
  again <- accessOBIS("Calanus", dates = "2010-06-14", bounding_box = bb)
  expect_equal(sf::st_drop_geometry(again), sf::st_drop_geometry(first))
  expect_equal(attr(again, "obis_retrieved"), attr(first, "obis_retrieved"))
})

test_that("cache keys are distinct for distinct queries", {
  key <- obis_cache_key("Calanus|2010-06-01|2010-06-30")
  expect_match(key, "^[0-9a-f]{32}$")
  expect_equal(key, obis_cache_key("Calanus|2010-06-01|2010-06-30"))
  expect_false(key == obis_cache_key("Calanus|2010-06-01|2010-06-29"))
})

# Network ---------------------------------------------------------------------

test_that("OBIS returns Calanus finmarchicus in the Gulf of Maine", {
  skip_if_no_network()
  skip_if_not_installed("jsonlite")
  withr::local_options(datamatch.cache = withr::local_tempdir())

  out <- suppressMessages(
    accessOBIS("Calanus finmarchicus", years = 2010, months = 1:12,
               bounding_box = bb))
  expect_s3_class(out, "sf")
  expect_gt(nrow(out), 0)
  expect_equal(source_of(out), "obis:v3")
  expect_true(all(out$aphiaID == 104464))
  expect_true(all(out$YEAR == 2010, na.rm = TRUE))
  coords <- sf::st_coordinates(out)
  expect_true(all(coords[, "X"] >= -70 & coords[, "X"] <= -66))
  expect_true(all(coords[, "Y"] >= 41 & coords[, "Y"] <= 44))
})

test_that("paging through OBIS returns every record once", {
  skip_if_no_network()
  skip_if_not_installed("jsonlite")

  got <- obis_fetch_period("Calanus finmarchicus", as.Date("2010-01-01"),
                           as.Date("2010-12-31"), obis_wkt(bb),
                           obis_default_fields(), FALSE, page_size = 30L)
  expect_gt(got$total, 30)
  expect_equal(nrow(got$records), got$total)
  expect_false(anyDuplicated(got$records$id) > 0)
})

test_that("OBIS refuses an unknown name by name", {
  skip_if_no_network()
  skip_if_not_installed("jsonlite")
  withr::local_options(datamatch.cache = withr::local_tempdir())

  expect_error(accessOBIS("Calanus finmarchicuss", years = 2010, months = 6,
                          bounding_box = bb),
               "does not recognise")
})
