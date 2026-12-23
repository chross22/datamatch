# Fetching at points, tested offline against a stand-in access function. It has
# the shape every real one shares - the common arguments, `points`, `tile`,
# `buffer`, and the one line that hands a points call to access_at_points() -
# and returns a regular 0.1-degree grid whose value is a known function of
# position and time, so every match can be checked by arithmetic. Each call it
# receives is recorded, so the tests can say which fetches were made.

fake_calls <- new.env()

fake_access <- function(vars, years = NULL, months = NULL, bounding_box,
                        dates = NULL, frequency = c("daily", "monthly"),
                        label = "grid", points = NULL, tile = 1, buffer = 0.25,
                        overwrite = FALSE) {
  if (!is.null(points)) return(access_at_points(sys.function(), environment()))
  frequency <- match.arg(frequency)
  fake_calls$log[[length(fake_calls$log) + 1]] <- list(
    years = years, months = months, dates = dates, box = bounding_box,
    frequency = frequency, label = label)

  times <- if (frequency == "monthly") {
    expand.grid(YEAR = years, MONTH = months, DAY = 1L)
  } else {
    d <- as.Date(dates)
    data.frame(YEAR = as.integer(format(d, "%Y")),
               MONTH = as.integer(format(d, "%m")),
               DAY = as.integer(format(d, "%d")))
  }
  # Cells at 0.1-degree centres (x.x5) inside the box.
  xs <- seq(ceiling(bounding_box$xmin * 10 - 0.5) + 0.5,
            floor(bounding_box$xmax * 10 - 0.5) + 0.5) / 10
  ys <- seq(ceiling(bounding_box$ymin * 10 - 0.5) + 0.5,
            floor(bounding_box$ymax * 10 - 0.5) + 0.5) / 10
  cells <- expand.grid(lon = xs, lat = ys)
  grid <- merge(cells, times)
  grid$SST <- round(grid$lon * 100 + grid$lat, 2) + grid$MONTH / 100 + grid$DAY / 1e4
  out <- sf::st_as_sf(grid, coords = c("lon", "lat"), crs = 4326)
  out <- out[c("YEAR", "MONTH", "DAY", "SST")]
  attr(out, "datamatch_step") <- if (frequency == "monthly") "month" else "day"
  stamp_source(out, "fake", label)
}

reset_calls <- function() fake_calls$log <- list()

# The value the fake grid holds at the cell nearest (lon, lat) on a date.
expected_sst <- function(lon, lat, month, day) {
  round((floor(lon * 10) + 0.5) / 10 * 100 + (floor(lat * 10) + 0.5) / 10, 2) +
    month / 100 + day / 1e4
}

stations <- data.frame(
  id = c("a", "b", "c"),
  lon = c(-69.52, -67.21, -69.48),
  lat = c(43.13, 42.44, 43.17),
  date = as.Date(c("2010-06-15", "2010-08-02", "2010-06-16"))
)

test_that("every access function takes points, tile and buffer before overwrite", {
  for (fn in c("accessCopernicus", "accessFVCOM", "accessHYCOM", "accessCCMP",
               "accessERDDAP", "accessCEFI", "accessOBDAAC")) {
    args <- names(formals(get(fn)))
    n <- length(args)
    expect_identical(args[(n - 3):n], c("points", "tile", "buffer", "overwrite"),
                     info = fn)
    expect_null(formals(get(fn))$points, info = fn)
  }
})

test_that("a data frame of stations comes back one row each, matched, in order", {
  reset_calls()
  out <- suppressMessages(fake_access(vars = "SST", points = stations))

  expect_s3_class(out, "sf")
  expect_equal(nrow(out), 3)
  expect_identical(out$id, stations$id)
  expect_equal(out$SST,
               expected_sst(stations$lon, stations$lat,
                            as.integer(format(stations$date, "%m")),
                            as.integer(format(stations$date, "%d"))))
  expect_identical(out$SST_source, rep("fake:grid", 3))
  expect_equal(out$LON, stations$lon)
  expect_equal(out$LAT, stations$lat)
  # Derived from the date column, and kept so the match can be seen.
  expect_true(all(c("YEAR", "MONTH", "DAY") %in% names(out)))
})

test_that("each tile is fetched alone, for its own days, in a buffered box", {
  reset_calls()
  expect_message(fake_access(vars = "SST", points = stations),
                 "Fetching 2 boxes for 3 point")
  log <- fake_calls$log
  expect_length(log, 2)

  gulf <- Filter(function(x) x$box$xmin < -69, log)[[1]]
  expect_equal(gulf$dates, as.Date(c("2010-06-15", "2010-06-16")))
  expect_equal(unlist(gulf$box),
               c(xmin = -69.52 - 0.25, xmax = -69.48 + 0.25,
                 ymin = 43.13 - 0.25, ymax = 43.17 + 0.25))

  bank <- Filter(function(x) x$box$xmin > -69, log)[[1]]
  expect_equal(bank$dates, as.Date("2010-08-02"))
})

test_that("tile = Inf makes one box around every point", {
  reset_calls()
  out <- fake_access(vars = "SST", points = stations, tile = Inf)
  expect_length(fake_calls$log, 1)
  expect_equal(fake_calls$log[[1]]$box$xmin, -69.52 - 0.25)
  expect_equal(fake_calls$log[[1]]$box$xmax, -67.21 + 0.25)
  expect_equal(nrow(out), 3)
})

test_that("other arguments are passed through to every fetch", {
  reset_calls()
  fake_access(vars = "SST", points = stations, label = "special", tile = Inf)
  expect_identical(fake_calls$log[[1]]$label, "special")
})

test_that("a monthly fetch asks per tile per year for that year's months", {
  pts <- data.frame(lon = c(-69.52, -69.42), lat = c(43.13, 43.22),
                    YEAR = c(2010, 2012), MONTH = c(6, 8))
  reset_calls()
  out <- suppressMessages(fake_access(vars = "SST", points = pts,
                                      frequency = "monthly"))
  log <- fake_calls$log
  expect_length(log, 2)
  asked <- vapply(log, function(x) paste(x$years, x$months), character(1))
  expect_setequal(asked, c("2010 6", "2012 8"))
  expect_null(log[[1]]$dates)
  expect_equal(out$SST, expected_sst(pts$lon, pts$lat, pts$MONTH, 1))
})

test_that("an sf of points is accepted and keeps its own CRS", {
  pts <- sf::st_as_sf(stations, coords = c("lon", "lat"), crs = 4326)
  pts <- sf::st_transform(pts, 32619)
  out <- suppressMessages(fake_access(vars = "SST", points = pts))
  expect_equal(sf::st_crs(out), sf::st_crs(32619))
  expect_equal(out$SST,
               expected_sst(stations$lon, stations$lat,
                            as.integer(format(stations$date, "%m")),
                            as.integer(format(stations$date, "%d"))))
})

test_that("stations with no times are matched at every date given", {
  fixed <- stations[c("id", "lon", "lat")]
  reset_calls()
  out <- suppressMessages(fake_access(
    vars = "SST", points = fixed, dates = c("2010-06-15", "2010-07-01")))
  expect_equal(nrow(out), 6)
  expect_identical(out$id, rep(c("a", "b", "c"), each = 2))
  expect_identical(out$MONTH, rep(c(6L, 7L), 3))
  expect_equal(out$SST, expected_sst(rep(fixed$lon, each = 2),
                                     rep(fixed$lat, each = 2),
                                     rep(c(6, 7), 3), rep(c(15, 1), 3)))
})

test_that("dates are refused for points that carry their own times", {
  expect_error(fake_access(vars = "SST", points = stations, dates = "2010-06-15"),
               "carry\\s+their own")
})

test_that("points without times, and without dates, are refused", {
  expect_error(fake_access(vars = "SST", points = stations[c("lon", "lat")]),
               "carries no times")
})

test_that("a box or months given with points is refused", {
  bb <- list(xmin = -70, xmax = -66, ymin = 41, ymax = 44)
  expect_error(fake_access(vars = "SST", points = stations, bounding_box = bb),
               "`bounding_box` cannot be given")
  expect_error(fake_access(vars = "SST", points = stations, years = 2010,
                           months = 6),
               "`years` and `months` cannot be given")
  # The real functions refuse it the same way, before reaching any server.
  expect_error(accessHYCOM(vars = "SST", points = stations, bounding_box = bb),
               "`bounding_box` cannot be given")
})

test_that("vars is required with points", {
  expect_error(fake_access(points = stations), "`vars` is required")
})

test_that("bad tile and buffer values are refused", {
  expect_error(fake_access(vars = "SST", points = stations, tile = 0), "`tile`")
  expect_error(fake_access(vars = "SST", points = stations, buffer = -1),
               "`buffer`")
  expect_error(fake_access(vars = "SST", points = stations, buffer = Inf),
               "`buffer`")
})

test_that("points without a position or a time are kept with NA, and said so", {
  pts <- stations
  pts$lon[2] <- NA
  pts$date[3] <- NA
  pts <- rbind(pts, data.frame(id = "d", lon = -69.5, lat = 43.1,
                               date = as.Date("2010-06-15")))
  expect_warning(
    out <- suppressMessages(fake_access(vars = "SST", points = pts)),
    "2 point\\(s\\) could not be fetched for \\(1 with no position, 1 with a missing")
  expect_equal(nrow(out), 4)
  expect_identical(out$id, c("a", "b", "c", "d"))
  expect_true(is.na(out$SST[2]) && is.na(out$SST[3]))
  expect_true(is.na(out$SST_source[2]))
  expect_false(is.na(out$SST[1]))
  expect_false(is.na(out$SST[4]))
  expect_true(is.na(out$LON[2]))
  expect_equal(out$LON[3], -69.48)
})

test_that("an impossible date is set aside rather than fetched", {
  pts <- data.frame(lon = c(-69.5, -69.5), lat = c(43.1, 43.1),
                    YEAR = 2010, MONTH = c(2, 6), DAY = c(30, 1))
  expect_warning(out <- fake_access(vars = "SST", points = pts),
                 "1 with an impossible time")
  expect_true(is.na(out$SST[1]))
  expect_false(is.na(out$SST[2]))
})

test_that("a buffer too small to reach a cell is warned about", {
  # With no buffer, the box around one point at 43.13 N holds no 0.1-degree
  # cell centre at all, so the nearest cell fetched (in another tile's box, or
  # none) cannot be trusted.
  pts <- data.frame(lon = c(-69.52, -69.51), lat = c(43.13, 43.14),
                    date = as.Date("2010-06-15"))
  expect_warning(
    tryCatch(fake_access(vars = "SST", points = pts, buffer = 0.03),
             error = function(e) NULL),
    "nearer\\s+cell outside the box may exist")
  # The default reaches several cells, and says nothing.
  expect_no_warning(fake_access(vars = "SST", points = pts))
})

test_that("an sf of lines is refused with the way to match it", {
  line <- sf::st_sf(geometry = sf::st_sfc(
    sf::st_linestring(rbind(c(-69, 43), c(-68, 43))), crs = 4326))
  line$date <- as.Date("2010-06-15")
  expect_error(fake_access(vars = "SST", points = line), "must be POINT")
})

test_that("a data frame without recognisable coordinates is refused", {
  expect_error(fake_access(vars = "SST", points = data.frame(x = 1, y = 2)),
               "no longitude column")
})

test_that("a Date cannot drive an hourly fetch", {
  hourly_fake <- fake_access
  formals(hourly_fake)$frequency <- c("hourly", "daily")
  expect_error(hourly_fake(vars = "SST", points = stations),
               "Date, which has none")
})

test_that("a failed fetch says which box it was", {
  failing <- function(vars, years = NULL, months = NULL, bounding_box,
                      dates = NULL, points = NULL, tile = 1, buffer = 0.25,
                      overwrite = FALSE) {
    if (!is.null(points)) return(access_at_points(sys.function(), environment()))
    stop("server said no")
  }
  expect_error(suppressMessages(failing(vars = "SST", points = stations)),
               "failed for box 1 of 2.*server said no")
})

# ---- network ----------------------------------------------------------------

test_that("MUR fetched at two stations matches a box fetched around them", {
  skip_if_no_network()

  two <- data.frame(id = c("a", "b"), lon = c(-68.9, -68.6), lat = c(43.1, 43.4),
                    date = as.Date("2015-06-15"))
  at <- try(accessERDDAP(vars = "SST", points = two, tile = Inf), silent = TRUE)
  skip_if(inherits(at, "try-error"), "ERDDAP unreachable")

  bb <- list(xmin = -69.15, xmax = -68.35, ymin = 42.85, ymax = 43.65)
  grid <- accessERDDAP(vars = "SST", dates = "2015-06-15", bounding_box = bb)
  by_hand <- matchData(sf::st_as_sf(two, coords = c("lon", "lat"), crs = 4326,
                                    remove = FALSE) |>
                         transform(YEAR = 2015L, MONTH = 6L, DAY = 15L), grid)

  expect_identical(at$id, c("a", "b"))
  expect_equal(at$SST, by_hand$SST)
  expect_identical(at$SST_source, rep("erddap:MUR", 2))
})
