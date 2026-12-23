#' Fetching at points
#'
#' Every access function takes `points`, as the alternative to a
#' `bounding_box` and a set of `years`/`months`/`dates`. With it, the function
#' works out where and when to fetch from the points themselves, fetches only
#' that, matches each point to it with [matchData()], and returns the points
#' with the matched columns added rather than the grid.
#'
#' ```r
#' stations <- data.frame(lon = c(-69.5, -67.2), lat = c(43.1, 42.4),
#'                        date = as.Date(c("2010-06-15", "2010-08-02")))
#'
#' accessHYCOM(vars = c("BOTT", "BOTS"), points = stations)
#' #> one row per station, with BOTT, BOTS, BOTT_source and BOTS_source
#' ```
#'
#' That is the same result as building a bounding box around the points,
#' fetching every day in it, and calling [matchData()], without fetching the
#' days and the water between the points that no point needs.
#'
#' @section What `points` can be:
#' \itemize{
#'   \item an `sf` object of `POINT` geometries, in any coordinate reference
#'     system. The result keeps that CRS.
#'   \item a data frame with one longitude and one latitude column, named
#'     `lon`, `long` or `longitude` and `lat` or `latitude`, in any case. Read
#'     as WGS 84 degrees, negative west.
#' }
#'
#' Lines and polygons are refused: a tow track or an area has no single
#' position to fetch around. Fetch a `bounding_box` covering them and use
#' [matchData()], which matches whole geometries.
#'
#' @section When each point is:
#' Times are read the way [matchData()] reads them: `YEAR`, `MONTH` and `DAY`
#' columns, recognised by the start of their name in any case (`Year`,
#' `month_utc`), plus `HOUR` for a sub-daily `frequency`. A monthly
#' `frequency` needs only the year and month.
#'
#' A table with none of those columns may instead carry exactly one `Date` or
#' `POSIXct` column, and `YEAR`/`MONTH`/`DAY` are derived from it and kept in
#' the result. A `POSIXct` is read in UTC, as the environmental data is, and
#' also gives `HOUR`. A `Date` has no hour, so it cannot drive an hourly fetch.
#'
#' Points that carry no time at all (fixed stations, say) can be given the times
#' to fetch in `dates`. Every point is then matched at every date, one row per
#' point per date, point by point. `dates` is refused when the points carry
#' times of their own, since it would be unclear which to use.
#'
#' @section Which fetches are made:
#' Points are binned into square lon/lat tiles `tile` degrees on a side, and
#' each occupied tile is fetched on its own: the box around that tile's points,
#' widened by `buffer` degrees on every side, for the days (or, at a monthly
#' `frequency`, the months) its points fall in. A monthly fetch is made per
#' tile per year, so that a point in June 2010 and one in August 2012 do not
#' fetch August 2010 and June 2012 as well.
#'
#' The default `tile = 1` keeps every box small, at the cost of one fetch per
#' occupied square degree. `tile = Inf` makes one box around all the points,
#' which is fewer, larger requests and the better choice for points packed
#' into one bay. A small `tile`, such as `0.1`, is close to one fetch per
#' point.
#'
#' Each fetch goes through the access function's own cache, keyed on its box,
#' so a repeated call with the same points and settings reads from disk.
#'
#' @section When `buffer` is too small:
#' `buffer` has to reach at least the nearest grid cell, or the cell a point is
#' matched to is merely the nearest *inside the box*. The default of 0.25
#' degrees is the coarsest grid here (CCMP) and several cells of the finer
#' ones.
#'
#' After each fetch, every point is checked: when its nearest fetched cell lies
#' farther away than the edge of the box, a nearer cell outside the box could
#' exist, and a warning gives how many points that was true of. It is expected
#' at the edge of a source's domain, such as a point on land, past the FVCOM
#' mesh, or near a coast where the cells are masked. Elsewhere it means
#' `buffer` should be larger.
#'
#' @section What is returned:
#' One row per row of `points` (per point per date when `dates` is given), in
#' the order given, with the columns [matchData()] adds: the variables, their
#' `<var>_source` columns, and `LON`/`LAT`.
#'
#' A point with no position, or with a missing or impossible time, cannot be
#' fetched for. It is kept, with `NA` in every matched column, and a warning
#' gives how many there were. Everything else [matchData()] warns about, such
#' as a period the source does not cover, is warned about here too.
#'
#' @param points <sf object or data frame> points to fetch at and match to,
#'   instead of `bounding_box`, `years`, `months`: see [fetching-at-points].
#'   `dates` is used with `points` only when the points carry no times of
#'   their own. The function then returns the points with the matched columns,
#'   not the grid.
#' @param tile <numeric> with `points`: the side, in degrees, of the lon/lat
#'   tiles the points are grouped into, one fetch per occupied tile. `Inf`
#'   fetches one box around all of them.
#' @param buffer <numeric> with `points`: degrees added to every side of each
#'   tile's box, so the nearest grid cell is inside it.
#' @name fetching-at-points
#' @seealso [matchData()], which every fetch at points ends in;
#'   [extract_at_points()], which chooses the source by name
NULL

#' Fetch at points on behalf of an access function
#'
#' Called first thing by each access function when `points` is given. It reads
#' that call's arguments from `env`, fetches each tile by calling `fn` again
#' without `points`, and matches the points to what comes back.
#'
#' @param fn the access function that was called
#' @param env its evaluation frame, holding the arguments as given
#' @return <sf object> the points, with the matched columns
#' @keywords internal
#' @noRd
access_at_points <- function(fn, env) {
  formal_names <- names(formals(fn))
  supplied <- function(n) {
    !eval(call("missing", as.name(n)), envir = env) && !is.null(get(n, envir = env))
  }

  points <- get("points", envir = env)
  tile <- get("tile", envir = env)
  buffer <- get("buffer", envir = env)

  if (!is.numeric(tile) || length(tile) != 1 || is.na(tile) || tile <= 0) {
    stop("`tile` must be one positive number of degrees, or Inf for one box ",
         "around every point.", call. = FALSE)
  }
  if (!is.numeric(buffer) || length(buffer) != 1 || !is.finite(buffer) ||
      buffer < 0) {
    stop("`buffer` must be one non-negative, finite number of degrees.",
         call. = FALSE)
  }

  # The points decide where and when to fetch. A box or a set of months given
  # as well would be either ignored or a second, conflicting answer, so neither
  # is accepted.
  conflicting <- Filter(supplied, c("bounding_box", "years", "months"))
  if (length(conflicting) > 0) {
    stop("`points` decides where and when to fetch, so ",
         paste0("`", conflicting, "`", collapse = " and "),
         " cannot be given with it.\nDrop ",
         if (length(conflicting) > 1) "them" else "it",
         ", or drop `points` and call matchData() on the grid.", call. = FALSE)
  }
  if (!supplied("vars")) {
    stop("`vars` is required: name the variables to fetch at the points.",
         call. = FALSE)
  }

  # Everything else the caller gave is passed through unchanged to each
  # fetch, and anything they did not give keeps its default there.
  passed <- setdiff(formal_names, c("bounding_box", "years", "months", "dates",
                                    "points", "tile", "buffer"))
  passed <- passed[!vapply(passed, function(n) {
    eval(call("missing", as.name(n)), envir = env)
  }, logical(1))]
  args <- mget(passed, envir = env)

  step <- points_step(fn, env)
  keys <- switch(step, month = c("YEAR", "MONTH"),
                 day = c("YEAR", "MONTH", "DAY"),
                 hour = c("YEAR", "MONTH", "DAY", "HOUR"))

  dates <- if (supplied("dates")) parse_dates(get("dates", envir = env)) else NULL
  pts <- points_as_sf(points)
  pts <- points_time(pts, keys, dates)

  order_key <- ".datamatch_point_order"
  pts[[order_key]] <- seq_len(nrow(pts))

  # Points that cannot be fetched for are set aside and returned with NA, as
  # matchData() keeps a row whose period is missing. Dropping them would change
  # the row count of the result without saying so.
  no_position <- sf::st_is_empty(pts)
  time_values <- sf::st_drop_geometry(pts)[keys]
  no_time <- !stats::complete.cases(time_values)
  day <- rep(as.Date(NA), nrow(pts))
  if (step == "month") {
    bad_time <- !no_time & !(time_values$MONTH %in% 1:12)
    day[!no_time & !bad_time] <- as.Date(sprintf(
      "%04d-%02d-01", as.integer(time_values$YEAR), as.integer(time_values$MONTH)
    )[!no_time & !bad_time])
  } else {
    day[!no_time] <- as.Date(ISOdate(time_values$YEAR, time_values$MONTH,
                                     time_values$DAY)[!no_time])
    bad_time <- !no_time & is.na(day)
    if (step == "hour") {
      bad_time <- bad_time | (!no_time & !(time_values$HOUR %in% 0:23))
    }
  }
  usable <- !no_position & !no_time & !bad_time

  if (!any(usable)) {
    stop("No point has both a position and a time, so there is nothing to ",
         "fetch.", call. = FALSE)
  }

  lonlat <- matrix(NA_real_, nrow(pts), 2)
  lonlat[usable, ] <- sf::st_coordinates(
    sf::st_transform(sf::st_geometry(pts)[usable], 4326))[, 1:2]

  # Tiles are numbered by the square they fall in. With tile = Inf every point
  # lands in square 0, which is one box around all of them.
  tile_id <- rep(NA_character_, nrow(pts))
  tile_id[usable] <- paste(floor(lonlat[usable, 1] / tile),
                           floor(lonlat[usable, 2] / tile))
  # At a monthly frequency the months are fetched as years x months, so a tile
  # is fetched once per year rather than taking every month of every year any
  # point is in.
  unit_id <- if (step == "month") {
    ifelse(usable, paste(tile_id, format(day, "%Y")), NA_character_)
  } else {
    tile_id
  }
  units <- unique(unit_id[usable])

  if (length(units) > 1) {
    message("Fetching ", length(units), " boxes for ", sum(usable),
            " point(s); see ?`fetching-at-points` for how they are chosen.")
  }

  matched <- vector("list", length(units))
  outside_box <- 0L
  for (i in seq_along(units)) {
    in_unit <- which(unit_id %in% units[i])
    ll <- lonlat[in_unit, , drop = FALSE]
    box <- list(xmin = min(ll[, 1]) - buffer, xmax = max(ll[, 1]) + buffer,
                ymin = max(min(ll[, 2]) - buffer, -90),
                ymax = min(max(ll[, 2]) + buffer, 90))

    when <- if (step == "month") {
      list(years = as.integer(format(day[in_unit][1], "%Y")),
           months = sort(unique(as.integer(format(day[in_unit], "%m")))))
    } else {
      list(dates = sort(unique(day[in_unit])))
    }

    env_dat <- tryCatch(
      do.call(fn, c(args, when, list(bounding_box = box))),
      error = function(e) {
        stop("Fetching at points failed for box ", i, " of ", length(units),
             " (lon ", round(box$xmin, 3), " to ", round(box$xmax, 3), ", lat ",
             round(box$ymin, 3), " to ", round(box$ymax, 3), "):\n",
             conditionMessage(e), call. = FALSE)
      })

    outside_box <- outside_box + points_beyond_box(ll, env_dat, box)
    matched[[i]] <- matchData(pts[in_unit, ], env_dat)
  }

  if (outside_box > 0) {
    warning(outside_box, " point(s) are farther from the nearest cell fetched ",
            "than from the edge of the box fetched around them,\nso a nearer ",
            "cell outside the box may exist. That is expected at the edge of ",
            "the source's\ndomain (on land, past a model mesh, beside masked ",
            "coastal cells). Elsewhere, increase\n`buffer` (now ", buffer,
            " degrees).", call. = FALSE)
  }

  result <- if (length(matched) == 1) matched[[1]] else do.call(rbind, matched)

  set_aside <- !usable
  if (any(set_aside)) {
    reasons <- c(
      if (any(no_position)) paste(sum(no_position), "with no position"),
      if (any(no_time & !no_position)) {
        paste(sum(no_time & !no_position), "with a missing",
              paste(keys, collapse = "/"))
      },
      if (any(bad_time & !no_position)) {
        paste(sum(bad_time & !no_position), "with an impossible time")
      })
    warning(sum(set_aside), " point(s) could not be fetched for (",
            paste(reasons, collapse = ", "), ").\nThey are kept, with NA in ",
            "every matched column.", call. = FALSE)

    aside <- pts[set_aside, ]
    for (col in setdiff(names(result), names(aside))) {
      aside[[col]] <- result[[col]][rep(NA_integer_, nrow(aside))]
    }
    coords <- matrix(NA_real_, nrow(aside), 2)
    has_geom <- !sf::st_is_empty(aside)
    if (any(has_geom)) {
      coords[has_geom, ] <- sf::st_coordinates(sf::st_geometry(aside)[has_geom])[, 1:2]
    }
    aside$LON <- coords[, 1]
    aside$LAT <- coords[, 2]
    result <- rbind(result, aside[names(result)])
  }

  result <- result[order(result[[order_key]]), ]
  result[[order_key]] <- NULL
  rownames(result) <- NULL
  result
}

#' The time step an access call will fetch at
#'
#' `"month"`, `"day"` or `"hour"`, from the `frequency` the caller gave or the
#' function's default. A source with no `frequency` is daily.
#'
#' @param fn,env as for `access_at_points()`
#' @return <char> one of `"month"`, `"day"`, `"hour"`
#' @keywords internal
#' @noRd
points_step <- function(fn, env) {
  if (!"frequency" %in% names(formals(fn))) return("day")
  frequency <- if (eval(quote(missing(frequency)), envir = env)) {
    eval(formals(fn)$frequency)[1]
  } else {
    get("frequency", envir = env)[1]
  }
  if (identical(frequency, "monthly")) return("month")
  if (grepl("hour", frequency)) return("hour")
  "day"
}

#' Turn what was passed as `points` into an sf object of points
#'
#' @param points an sf object or a data frame with longitude and latitude
#' @return <sf object> with a CRS; a row without a position has an empty point
#' @keywords internal
#' @noRd
points_as_sf <- function(points) {
  if (inherits(points, "sfc")) points <- sf::st_sf(geometry = points)

  if (inherits(points, "sf")) {
    if (is.na(sf::st_crs(points))) {
      stop("`points` has no coordinate reference system, so where it is cannot ",
           "be known.\nSet one with sf::st_crs(points) <- 4326 for ",
           "longitude/latitude.", call. = FALSE)
    }
    types <- unique(as.character(sf::st_geometry_type(points[!sf::st_is_empty(points), ])))
    if (length(setdiff(types, "POINT")) > 0) {
      stop("`points` must be POINT geometries; it holds ",
           paste(setdiff(types, "POINT"), collapse = ", "), ".\nFor tracks or ",
           "areas, fetch a bounding_box covering them and use matchData(), ",
           "which matches whole geometries.", call. = FALSE)
    }
    return(points)
  }

  if (!is.data.frame(points)) {
    stop("`points` must be an sf object of points or a data frame with ",
         "longitude and latitude columns.", call. = FALSE)
  }

  find_column <- function(pattern, what) {
    hit <- names(points)[grepl(pattern, names(points), ignore.case = TRUE)]
    if (length(hit) == 1) return(hit)
    if (length(hit) == 0) {
      stop("`points` has no ", what, " column. One named ",
           if (what == "longitude") "lon, long or longitude" else "lat or latitude",
           " (any case) is read as\n", what, " in degrees; or pass an sf ",
           "object.", call. = FALSE)
    }
    stop("`points` has more than one ", what, " column: ",
         paste(hit, collapse = ", "), ". Keep the one meant.", call. = FALSE)
  }
  lon <- find_column("^(lon|long|longitude)$", "longitude")
  lat <- find_column("^(lat|latitude)$", "latitude")
  for (col in c(lon, lat)) {
    if (!is.numeric(points[[col]])) {
      stop("`points$", col, "` must be numeric degrees.", call. = FALSE)
    }
  }

  sf::st_as_sf(as.data.frame(points), coords = c(lon, lat), crs = 4326,
               remove = FALSE, na.fail = FALSE)
}

#' Make sure the points carry the time columns a fetch needs
#'
#' Uses columns [matchData()] would recognise, else derives them from a single
#' `Date` or `POSIXct` column, else, for points with no time, crosses them with
#' `dates`.
#'
#' @param pts <sf object> the points
#' @param keys <char> the time columns needed
#' @param dates <Date> or `NULL`: times to give points that carry none
#' @return <sf object> `pts` with the time columns named as in `keys`
#' @keywords internal
#' @noRd
points_time <- function(pts, keys, dates) {
  geom <- attr(pts, "sf_column")
  plain <- sf::st_drop_geometry(pts)
  date_cols <- names(plain)[vapply(plain, inherits, logical(1),
                                   what = c("Date", "POSIXt"))]
  # Any column that starts with a time word means the table is meant to carry
  # its times that way; standardize_time_columns() then says what is missing.
  prefixes <- paste0("^(", paste(tolower(keys), collapse = "|"), ")")
  time_named <- setdiff(names(plain)[grepl(prefixes, tolower(names(plain)))],
                        c(date_cols, day_of_year_names))
  time_named <- time_named[!tolower(time_named) %in% day_of_year_names]
  has_time <- length(time_named) > 0 || length(date_cols) > 0

  if (!is.null(dates)) {
    if (has_time) {
      stop("`dates` gives times to points that carry none, but these carry ",
           "their own (",
           paste(c(time_named, date_cols), collapse = ", "), ").\nDrop ",
           "`dates` to fetch at each point's own time.", call. = FALSE)
    }
    if ("HOUR" %in% keys) {
      stop("A sub-daily fetch matches on the hour, and `dates` has none.\n",
           "Give the points a POSIXct time column instead.", call. = FALSE)
    }
    # Every point at every date, point by point.
    n <- nrow(pts)
    pts <- pts[rep(seq_len(n), each = length(dates)), ]
    stamp <- rep(dates, times = n)
    pts$YEAR <- as.integer(format(stamp, "%Y"))
    pts$MONTH <- as.integer(format(stamp, "%m"))
    pts$DAY <- as.integer(format(stamp, "%d"))
    rownames(pts) <- NULL
    return(pts)
  }

  if (length(time_named) == 0 && length(date_cols) == 1) {
    stamp <- plain[[date_cols]]
    if ("HOUR" %in% keys && !inherits(stamp, "POSIXt")) {
      stop("A sub-daily fetch matches on the hour, and `", date_cols, "` is a ",
           "Date, which has none.\nMake it a POSIXct, or add an HOUR column ",
           "(UTC).", call. = FALSE)
    }
    stamp <- as.POSIXlt(stamp, tz = "UTC")
    pts$YEAR <- stamp$year + 1900L
    pts$MONTH <- stamp$mon + 1L
    pts$DAY <- stamp$mday
    if (inherits(plain[[date_cols]], "POSIXt")) pts$HOUR <- stamp$hour
    return(pts)
  }

  if (length(time_named) == 0 && length(date_cols) > 1) {
    stop("`points` has no YEAR/MONTH/DAY columns and more than one date column ",
         "(", paste(date_cols, collapse = ", "), ").\nKeep the one that says ",
         "when each point is.", call. = FALSE)
  }
  if (!has_time) {
    stop("`points` carries no times: no YEAR/MONTH/DAY columns and no Date or ",
         "POSIXct column.\nAdd one, or give `dates` to fetch every point at ",
         "those dates.", call. = FALSE)
  }

  # standardize_time_columns() speaks of `dat`, which is matchData()'s name for
  # the same thing; its message is otherwise the one wanted.
  tryCatch(standardize_time_columns(pts, keys), error = function(e) {
    stop(sub("`dat`", "`points`", conditionMessage(e), fixed = TRUE),
         call. = FALSE)
  })
}

#' Count points that may have a nearer cell outside their box
#'
#' A point whose nearest fetched cell is farther away than the nearest edge of
#' the box was matched to the nearest cell *in the box*, which need not be the
#' nearest cell. Distances are equirectangular, which is ample for comparing
#' two distances to the same point.
#'
#' @param ll <matrix> the points' longitude and latitude
#' @param env_dat <sf object> what the fetch returned
#' @param box <list> the box it was fetched for
#' @return <integer> how many points
#' @keywords internal
#' @noRd
points_beyond_box <- function(ll, env_dat, box) {
  if (nrow(env_dat) == 0) return(nrow(ll))
  cells <- unique(sf::st_coordinates(sf::st_transform(sf::st_geometry(env_dat), 4326))[, 1:2, drop = FALSE])
  coslat <- cos(ll[, 2] * pi / 180)
  beyond <- vapply(seq_len(nrow(ll)), function(i) {
    d_cell <- min(sqrt(((cells[, 1] - ll[i, 1]) * coslat[i])^2 +
                         (cells[, 2] - ll[i, 2])^2))
    d_edge <- min((ll[i, 1] - box$xmin) * coslat[i], (box$xmax - ll[i, 1]) * coslat[i],
                  ll[i, 2] - box$ymin, box$ymax - ll[i, 2])
    d_cell > d_edge + 1e-9
  }, logical(1))
  sum(beyond)
}
