#' Access species occurrence records from OBIS
#'
#' Downloads occurrence records from the Ocean Biodiversity Information System
#' (OBIS) and returns them as an `sf` point object with `YEAR`, `MONTH`, `DAY`
#' and `HOUR` columns, ready to pass to [matchData()] as `dat`.
#'
#' @section The observations side, not a covariate:
#' Every other access function returns a covariate grid, which goes to
#' [matchData()] as `source`. This one returns observations, which go as `dat`:
#'
#' ```
#' calanus <- accessOBIS("Calanus finmarchicus", years = 2010, months = 1:12,
#'                       bounding_box = bb)
#' env <- accessCopernicus(vars = "SST", years = 2010, months = 1:12,
#'                         bounding_box = bb)
#' matched <- matchData(calanus, env)
#' ```
#'
#' The arguments are in the same order as the other access functions, with
#' `taxa` in the place of `vars`.
#'
#' @section What a record's date means here:
#' An OBIS record is dated by an `eventDate` that may be an instant, a day, a
#' month, a year or a range. `YEAR`, `MONTH` and `DAY` are filled only to the
#' precision the record actually has: a record dated `2005-06` gets `YEAR` and
#' `MONTH` and an `NA` `DAY`, and a record dated `2005` gets `YEAR` alone. No
#' day is invented. [matchData()] keeps such a row, gives it `NA` for every
#' matched column, and warns with the count, so a daily match against
#' month-precision records is visible rather than silently wrong. The
#' `date_precision` column says which case each row is: `"hour"`, `"day"`,
#' `"month"`, `"year"` or `"range"`.
#'
#' `HOUR` is filled only when `eventDate` is a single instant with a stated
#' time zone (`Z` or an offset such as `+01`), and then `YEAR`, `MONTH`, `DAY`
#' and `HOUR` are all the UTC values, as the covariate grids are. A time with no
#' zone cannot be placed in UTC, so its `HOUR` is `NA` and its date is the date
#' as recorded.
#'
#' @section Which records a period returns:
#' A record is returned when its whole date range lies inside a requested
#' period. OBIS's own date filter is looser: it returns a record dated only to
#' `2005` for a request covering the second half of 2005. Such records are
#' removed after download, and the count removed is reported in a message.
#'
#' `years` and `months` request whole months, and contiguous months are
#' requested as one period. `dates` requests single days, so a record dated
#' only to a month is never returned for a `dates` request.
#'
#' @section Taxa:
#' A taxon is a scientific name, matched exactly against the World Register of
#' Marine Species (WoRMS), or a WoRMS AphiaID given as a number. A name OBIS
#' does not recognise is an error. A taxon includes every taxon below it, so
#' `"Calanus"` returns records of each *Calanus* species; the `scientificName`
#' column gives the name each record was identified to, and `taxon_requested`
#' the name or AphiaID it was requested under. A record matched by more than
#' one requested taxon is returned once, with each requested taxon listed in
#' `taxon_requested`.
#'
#' @section When nothing is found:
#' A query that matches no records is reported by name. When every requested
#' taxon returns nothing the call is an error; when only some do, a warning
#' names them. An empty result is an answer from OBIS, not a failed download.
#' A failed download is always an error: a period missing from the result
#' would look the same as a period with no records.
#'
#' @section Absences, quality flags and depth:
#' OBIS leaves absence records out of a query unless asked. `absences = TRUE`
#' includes them, and `occurrenceStatus` and `absence` say which rows are
#' which. Records OBIS has flagged in quality control are kept; the `flags`
#' column lists the flags, comma-separated, and the number flagged `on_land` is
#' reported, since [matchData()] joins every row to its nearest grid cell
#' however far away that is. `depth`, `minimumDepthInMeters` and
#' `maximumDepthInMeters` are the sampling depth as recorded; nothing is
#' matched on depth.
#'
#' @section Caching:
#' Each taxon and period is cached under the datamatch cache, as for every
#' other source, so a repeated call does not query OBIS again. OBIS grows as
#' datasets are published and revised, so a cached result is OBIS as it was on
#' the day it was downloaded. The `obis_retrieved` attribute of the result
#' gives that date range; `overwrite = TRUE` downloads again.
#'
#' @section What to cite:
#' OBIS asks for a general citation and a citation of each dataset used
#' (<https://manual.obis.org/citing.html>). The general citation is *OBIS
#' (YEAR) Ocean Biodiversity Information System. Intergovernmental
#' Oceanographic Commission of UNESCO. <https://obis.org>*. The `dataset_id`
#' column identifies each record's dataset, whose citation is on its landing
#' page at `https://obis.org/dataset/<dataset_id>`. Each record carries its own
#' `license`.
#'
#' @param taxa scientific names (character) or WoRMS AphiaIDs (numeric) to
#'   request. Each is queried separately.
#' @param years <numeric> years to read. Required unless `dates` is given.
#' @param months <numeric> months to read. Required unless `dates` is given.
#' @param bounding_box <list> named list with `xmin`, `xmax`, `ymin`, `ymax` in
#'   degrees, longitudes negative west, or an `sf`/`sfc` object, whose bounding
#'   box is taken in WGS84. A box crossing the antimeridian is refused.
#' @param dates the exact dates to read, as `YYYYMMDD` strings, `YYYY-MM-DD`
#'   strings, or `Date` objects
#' @param absences <logical> include absence records, which OBIS leaves out by
#'   default
#' @param fields <char> further OBIS record fields to return, beyond the
#'   default set, such as `"recordedBy"` or `"samplingProtocol"`. Returned as
#'   text.
#' @param overwrite <logical> download again periods already cached
#' @return <sf object> one row per occurrence record, in WGS84, with the OBIS
#'   fields `id`, `occurrenceID`, `scientificName`, `aphiaID`,
#'   `occurrenceStatus`, `absence`, `basisOfRecord`, `eventDate`,
#'   `individualCount`, `depth`, `minimumDepthInMeters`,
#'   `maximumDepthInMeters`, `coordinateUncertaintyInMeters`, `dataset_id`,
#'   `datasetName`, `institutionCode`, `license` and `flags`; `date_start` and
#'   `date_end` as dates; `date_precision`; `taxon_requested`; and `YEAR`,
#'   `MONTH`, `DAY` and `HOUR`.
#' @examples
#' \dontrun{
#' bb <- list(xmin = -70, xmax = -66, ymin = 41, ymax = 44)
#'
#' calanus <- accessOBIS("Calanus finmarchicus", years = 2010, months = 6:8,
#'                       bounding_box = bb)
#' table(calanus$date_precision)
#'
#' # By AphiaID, with absences
#' cod <- accessOBIS(126436, years = 2015, months = 1:12, bounding_box = bb,
#'                   absences = TRUE)
#'
#' matched <- matchData(calanus, accessERDDAP(vars = "SST", years = 2010,
#'                                            months = 6:8, bounding_box = bb))
#' }
#' @seealso [matchData()], which takes the result as `dat`
#' @export
accessOBIS <- function(taxa, years = NULL, months = NULL, bounding_box,
                       dates = NULL, absences = FALSE, fields = NULL,
                       overwrite = FALSE) {
  if (!requireNamespace("jsonlite", quietly = TRUE)) {
    stop("Reading OBIS needs the jsonlite package, which datamatch suggests ",
         "rather than requires.\nInstall it with:  install.packages(\"jsonlite\")",
         call. = FALSE)
  }

  taxa <- obis_check_taxa(taxa)

  if (!is.logical(absences) || length(absences) != 1 || is.na(absences)) {
    stop("`absences` must be TRUE or FALSE.", call. = FALSE)
  }
  if (!is.null(fields) && (!is.character(fields) || anyNA(fields))) {
    stop("`fields` must be a character vector of OBIS field names.",
         call. = FALSE)
  }
  fields <- union(obis_default_fields(), fields)

  if (!is.null(dates)) {
    if (!is.null(years) || !is.null(months)) {
      stop("`dates` already names which days to read, so `years` and `months` ",
           "are not used with it.", call. = FALSE)
    }
    days <- parse_dates(dates)
  } else {
    if (is.null(years) || is.null(months)) {
      stop("`years` and `months` are required, unless `dates` names the days ",
           "to read.", call. = FALSE)
    }
    days <- do.call(c, lapply(years, function(y) {
      do.call(c, lapply(months, function(m) {
        start <- lubridate::ymd(paste(y, m, 1, sep = "-"))
        seq(start, by = "day", length.out = lubridate::days_in_month(start))
      }))
    }))
    days <- sort(unique(days))
  }

  stop_if_future(days, "OBIS")

  periods <- obis_periods(days)
  wkt <- obis_wkt(bounding_box)

  # One cache entry per taxon and period. The key is an MD5 digest rather than
  # short_hash() from copernicus_cli.R: short_hash() is known to collide (a
  # separate fix is pending), and two colliding OBIS queries would serve one
  # taxon's records under another's name with nothing to show for it.
  work <- expand.grid(taxon = seq_along(taxa), period = seq_len(nrow(periods)))
  paths <- vapply(seq_len(nrow(work)), function(i) {
    taxon <- taxa[[work$taxon[i]]]
    period <- periods[work$period[i], ]
    key <- obis_cache_key(paste(
      obis_taxon_param(taxon), format(period$start), format(period$end), wkt,
      paste(sort(fields), collapse = ","), absences, sep = "|"))
    copernicus_cache("obis", paste0(key, ".rds"))
  }, character(1))

  needed <- if (overwrite) rep(TRUE, nrow(work)) else !file.exists(paths)
  failures <- character()

  for (i in which(needed)) {
    taxon <- taxa[[work$taxon[i]]]
    period <- periods[work$period[i], ]
    entry <- tryCatch(
      obis_fetch_period(taxon, period$start, period$end, wkt, fields, absences),
      error = function(e) e)
    if (inherits(entry, "error")) {
      # An unknown name is the caller's to fix, and the same for every period,
      # so it stops here rather than being collected period by period.
      if (inherits(entry, "obis_name_not_found")) stop(entry)
      failures <- c(failures, paste0("  ", obis_taxon_label(taxon), ", ",
                                     format(period$start), " to ",
                                     format(period$end), ": ",
                                     conditionMessage(entry)))
      next
    }
    save_rds_atomic(entry, paths[i])
  }

  if (length(failures) > 0) {
    stop(length(failures), " OBIS request(s) failed:\n",
         paste(utils::head(failures, 5), collapse = "\n"),
         if (length(failures) > 5) "\n  ..." else "",
         "\nNo partial result is returned, because a period missing from it ",
         "would look\nthe same as a period with no records. The requests that ",
         "did succeed are cached,\nso re-running retries only the failures.",
         call. = FALSE)
  }

  entries <- lapply(paths, readRDS)
  obis_assemble(entries, work, taxa, periods)
}

#' The OBIS API this package reads
#'
#' @return the base URL of the OBIS v3 REST API
#' @keywords internal
obis_api <- function() {
  "https://api.obis.org/v3"
}

#' The OBIS record fields returned by default
#'
#' `id` is needed for paging, and `decimalLongitude`, `decimalLatitude`,
#' `date_start` and `date_end` for the geometry and the time columns. The rest
#' are what is needed to judge and cite a record. OBIS also attaches its own
#' environmental lookups (`sst`, `sss`, `bathymetry`) to each record; those are
#' left out, since a lower-case `sst` beside a matched `SST` from another
#' source invites the two to be confused.
#'
#' @return <char> field names
#' @keywords internal
obis_default_fields <- function() {
  c("id", "occurrenceID", "scientificName", "aphiaID", "occurrenceStatus",
    "absence", "basisOfRecord", "eventDate", "date_start", "date_end",
    "decimalLongitude", "decimalLatitude", "coordinateUncertaintyInMeters",
    "individualCount", "depth", "minimumDepthInMeters", "maximumDepthInMeters",
    "dataset_id", "datasetName", "institutionCode", "license", "flags")
}

#' Check the `taxa` argument and split it into single taxa
#'
#' @param taxa the `taxa` argument as the caller wrote it
#' @return a list, one element per distinct taxon, each a string or a whole
#'   number
#' @keywords internal
obis_check_taxa <- function(taxa) {
  if (missing(taxa) || length(taxa) == 0) {
    stop("`taxa` is empty. Give scientific names, or WoRMS AphiaIDs as ",
         "numbers.", call. = FALSE)
  }
  if (is.numeric(taxa)) {
    bad <- is.na(taxa) | taxa <= 0 | taxa != round(taxa)
    if (any(bad)) {
      stop("A numeric taxon is a WoRMS AphiaID, a positive whole number. ",
           "Not one: ", paste(taxa[bad], collapse = ", "), call. = FALSE)
    }
    return(as.list(unique(as.integer(taxa))))
  }
  if (is.character(taxa)) {
    taxa <- trimws(taxa)
    if (anyNA(taxa) || any(!nzchar(taxa))) {
      stop("`taxa` contains an empty or missing name.", call. = FALSE)
    }
    return(as.list(unique(taxa)))
  }
  stop("`taxa` must be scientific names (character) or WoRMS AphiaIDs ",
       "(numeric), not ", class(taxa)[1], ".", call. = FALSE)
}

#' The query parameter that selects one taxon
#'
#' @param taxon a scientific name or an AphiaID
#' @return <char> `scientificname=...` or `taxonid=...`, URL-encoded
#' @keywords internal
obis_taxon_param <- function(taxon) {
  if (is.numeric(taxon)) {
    paste0("taxonid=", taxon)
  } else {
    paste0("scientificname=", utils::URLencode(taxon, reserved = TRUE))
  }
}

#' A taxon as it is named in messages
#'
#' @param taxon a scientific name or an AphiaID
#' @return <char> the taxon, quoted if a name
#' @keywords internal
obis_taxon_label <- function(taxon) {
  if (is.numeric(taxon)) paste0("AphiaID ", taxon) else paste0("'", taxon, "'")
}

#' Group requested days into contiguous periods
#'
#' Each period becomes one OBIS query, so a run of consecutive days, or of
#' consecutive whole months, costs one query rather than one per day.
#'
#' @param days <Date> sorted, unique days
#' @return a data frame with `start` and `end` columns, one row per period
#' @keywords internal
obis_periods <- function(days) {
  days <- sort(unique(days))
  breaks <- c(TRUE, diff(as.integer(days)) != 1)
  # A run starts where a break is, and ends on the day before the next break.
  data.frame(start = days[breaks], end = days[c(breaks[-1], TRUE)])
}

#' Write a bounding box as the WKT polygon OBIS filters on
#'
#' @param bounding_box a named list with `xmin`, `xmax`, `ymin`, `ymax`, or an
#'   `sf`/`sfc` object
#' @return <char> a `POLYGON((...))` string in longitude/latitude
#' @keywords internal
obis_wkt <- function(bounding_box) {
  if (inherits(bounding_box, c("sf", "sfc"))) {
    # OBIS takes degrees. A box in a projected CRS read as degrees would select
    # somewhere else entirely, so the object is put in WGS84 first.
    if (!is.na(sf::st_crs(bounding_box))) {
      bounding_box <- sf::st_transform(bounding_box, 4326)
    }
    bounding_box <- sf::st_bbox(bounding_box)
  }
  missing_edges <- setdiff(c("xmin", "xmax", "ymin", "ymax"),
                           names(bounding_box))
  if (length(missing_edges) > 0) {
    stop("bounding_box is missing: ", paste(missing_edges, collapse = ", "),
         call. = FALSE)
  }
  bb <- vapply(c("xmin", "xmax", "ymin", "ymax"),
               function(edge) as.numeric(bounding_box[[edge]]), numeric(1))
  if (anyNA(bb)) {
    stop("bounding_box has a missing edge value.", call. = FALSE)
  }
  if (any(abs(bb[c("xmin", "xmax")]) > 180) ||
      any(abs(bb[c("ymin", "ymax")]) > 90)) {
    stop("bounding_box must be in degrees, longitude -180 to 180 (negative ",
         "west) and latitude -90 to 90.", call. = FALSE)
  }
  if (bb[["ymin"]] >= bb[["ymax"]]) {
    stop("bounding_box has ymin >= ymax.", call. = FALSE)
  }
  if (bb[["xmin"]] >= bb[["xmax"]]) {
    stop("bounding_box has xmin >= xmax. A box crossing the antimeridian is ",
         "not supported;\nrequest the two sides as separate calls and bind ",
         "the results.", call. = FALSE)
  }

  number <- function(x) format(x, scientific = FALSE, digits = 15, trim = TRUE)
  corners <- list(c("xmin", "ymin"), c("xmax", "ymin"), c("xmax", "ymax"),
                  c("xmin", "ymax"), c("xmin", "ymin"))
  paste0("POLYGON((", paste(vapply(corners, function(corner) {
    paste(number(bb[[corner[1]]]), number(bb[[corner[2]]]))
  }, character(1)), collapse = ","), "))")
}

#' Build one OBIS occurrence request
#'
#' @param taxon a scientific name or an AphiaID
#' @param start,end <Date> the period
#' @param wkt <char> the polygon, from [obis_wkt()]
#' @param fields <char> the fields to return
#' @param absences <logical> include absence records
#' @param after <char> the `id` of the last record of the previous page, or
#'   `NULL` for the first page
#' @param size <integer> records per page; OBIS allows at most 10,000
#' @return the request URL
#' @keywords internal
obis_query_url <- function(taxon, start, end, wkt, fields, absences,
                           after = NULL, size = 10000L) {
  query <- c(
    obis_taxon_param(taxon),
    paste0("geometry=", utils::URLencode(wkt, reserved = TRUE)),
    paste0("startdate=", format(start)),
    paste0("enddate=", format(end)),
    if (absences) "absence=include",
    paste0("fields=", paste(fields, collapse = ",")),
    paste0("size=", size),
    if (!is.null(after)) paste0("after=", after))
  paste0(obis_api(), "/occurrence?", paste(query, collapse = "&"))
}

#' Read one OBIS response
#'
#' OBIS reports some failures in the body of a successful response, as an
#' `error` field beside an empty result, rather than by status code. An unknown
#' name is one of them (`NAME_NOT_FOUND`), and is raised as a condition of its
#' own class so the caller can stop on it at once. Any other `error` is raised
#' too, rather than being read as a query that matched nothing.
#'
#' @param url <char> the request
#' @param taxon the taxon requested, for the message
#' @return the parsed body, a list with `total` and `results`
#' @keywords internal
obis_get_json <- function(url, taxon = NULL) {
  con <- url(url)
  text <- tryCatch(readLines(con, warn = FALSE),
                   error = function(e) e, warning = function(w) w)
  close(con)
  if (inherits(text, "condition")) {
    stop("could not read ", url, "\n    ", conditionMessage(text),
         call. = FALSE)
  }
  obis_parse_response(paste(text, collapse = "\n"), url, taxon)
}

#' Parse the text of an OBIS response
#'
#' Kept apart from the request so the parsing can be tested without a network.
#'
#' @inheritParams obis_get_json
#' @param text <char> the response body
#' @return the parsed body, a list with `total` and `results`
#' @keywords internal
obis_parse_response <- function(text, url, taxon = NULL) {
  body <- tryCatch(jsonlite::fromJSON(text, simplifyVector = TRUE),
                   error = function(e) e)
  if (inherits(body, "error") || !is.list(body)) {
    stop("OBIS answered with something that is not JSON:\n    ", url,
         call. = FALSE)
  }
  if (!is.null(body$error)) {
    if (identical(body$error, "NAME_NOT_FOUND")) {
      what <- if (is.null(taxon)) "the requested taxon" else
        obis_taxon_label(taxon)
      stop(errorCondition(
        paste0("OBIS does not recognise ", what, ".\n",
               "Names are matched exactly against WoRMS ",
               "(https://www.marinespecies.org): check the spelling,\nuse the ",
               "accepted name rather than a synonym, or give the AphiaID as ",
               "a number."),
        class = "obis_name_not_found", call = NULL))
    }
    stop("OBIS reported an error: ", body$error, "\n    ", url, call. = FALSE)
  }
  if (is.null(body$total) || !"results" %in% names(body)) {
    stop("OBIS answered without `total` and `results`; the API may have ",
         "changed.\n    ", url, call. = FALSE)
  }
  body
}

#' Turn one page of OBIS results into a data frame with fixed columns
#'
#' A field absent from every record of a page is absent from the JSON, so the
#' columns are filled in here: every page then has the same columns with the
#' same types, whatever it happened to contain.
#'
#' @param results the `results` element of a parsed response
#' @param fields <char> the fields requested
#' @return a data frame with one column per field
#' @keywords internal
obis_records_frame <- function(results, fields) {
  n <- if (is.data.frame(results)) nrow(results) else 0L
  numeric_fields <- c("aphiaID", "date_start", "date_end", "decimalLongitude",
                      "decimalLatitude", "coordinateUncertaintyInMeters",
                      "depth", "minimumDepthInMeters", "maximumDepthInMeters")
  frame <- data.frame(row.names = seq_len(n))
  for (field in fields) {
    value <- if (n > 0 && field %in% names(results)) results[[field]] else
      rep(NA, n)
    if (is.list(value)) {
      # `flags` is an array per record; anything else arriving as a list is
      # treated the same way rather than dropped.
      value <- vapply(value, function(v) {
        if (length(v) == 0) NA_character_ else
          paste(as.character(unlist(v)), collapse = ",")
      }, character(1))
    }
    frame[[field]] <- if (field %in% numeric_fields) {
      as.numeric(value)
    } else if (field == "absence") {
      as.logical(value)
    } else {
      as.character(value)
    }
  }
  rownames(frame) <- NULL
  frame
}

#' Download every record of one taxon in one period
#'
#' Pages through `/occurrence` with `after`, the `id` of the last record of the
#' previous page, which is how the OBIS API pages a result past the first
#' 10,000 records. The number of records received is checked against the total
#' OBIS reported, and a shortfall is an error rather than a smaller result.
#'
#' @inheritParams obis_query_url
#' @param page_size <integer> records per page
#' @return a list with `records` (a data frame), `total`, `query` and
#'   `retrieved`
#' @keywords internal
obis_fetch_period <- function(taxon, start, end, wkt, fields, absences,
                              page_size = 10000L) {
  pages <- list()
  received <- 0
  after <- NULL
  total <- NA_real_
  repeat {
    url <- obis_query_url(taxon, start, end, wkt, fields, absences,
                          after = after, size = page_size)
    body <- obis_get_json(url, taxon)
    if (is.na(total)) {
      total <- as.numeric(body$total)
      if (total > 100000) {
        message("OBIS holds ", format(total, big.mark = ","), " records of ",
                obis_taxon_label(taxon), " for ", format(start), " to ",
                format(end), ";\nfetching them in ",
                ceiling(total / page_size), " pages.")
      }
    }
    page <- obis_records_frame(body$results, fields)
    if (nrow(page) == 0) break
    pages[[length(pages) + 1]] <- page
    received <- received + nrow(page)
    if (received >= total || nrow(page) < page_size) break
    last <- page$id[nrow(page)]
    if (is.na(last) || identical(last, after)) {
      stop("OBIS paging did not advance past record ", last, call. = FALSE)
    }
    after <- last
  }

  if (received != total) {
    stop("OBIS reported ", total, " records but ", received,
         " were received.", call. = FALSE)
  }

  records <- if (length(pages) == 0) obis_records_frame(list(), fields) else
    dplyr::bind_rows(pages)
  list(records = records, total = total,
       query = obis_query_url(taxon, start, end, wkt, fields, absences,
                              size = page_size),
       retrieved = Sys.time())
}

#' A cache key for one OBIS query
#'
#' An MD5 digest of the query description, taken with [tools::md5sum()] on a
#' temporary file because base R before 4.5 has no way to hash a string in
#' memory. See the comment in [accessOBIS()] on why `short_hash()` is not used.
#'
#' @param x <char> a description of the query
#' @return <char> 32 hexadecimal characters
#' @keywords internal
obis_cache_key <- function(x) {
  file <- tempfile()
  on.exit(unlink(file))
  writeBin(charToRaw(enc2utf8(x)), file)
  unname(tools::md5sum(file))
}

#' Read a single instant, with its time zone, from an OBIS `eventDate`
#'
#' Accepts `YYYY-MM-DD hh:mm[:ss[.fff]]` with a `T` or a space before the time,
#' followed by `Z` or an offset written `+hh`, `+hhmm` or `+hh:mm`. Anything
#' else, including a time with no zone and every kind of range, gives `NA`:
#' without a zone the instant cannot be placed in UTC.
#'
#' @param x <char> `eventDate` values
#' @return a list with `utc`, the instant in UTC as `POSIXct`, and `local`, the
#'   calendar date as written, as `Date`; both `NA` where `x` is not an instant
#'   with a zone
#' @keywords internal
obis_parse_instant <- function(x) {
  pattern <- paste0("^([0-9]{4}-[0-9]{2}-[0-9]{2})[T ]([0-9]{2}):([0-9]{2})",
                    "(?::([0-9]{2})(?:[.][0-9]+)?)?\\s*",
                    "(Z|[+-][0-9]{2}(?::?[0-9]{2})?)$")
  parts <- regmatches(x, regexec(pattern, x, perl = TRUE))
  utc <- rep(as.POSIXct(NA, tz = "UTC"), length(x))
  local <- rep(as.Date(NA), length(x))
  for (i in seq_along(parts)) {
    p <- parts[[i]]
    if (length(p) != 6) next
    day <- as.Date(p[2], format = "%Y-%m-%d")
    if (is.na(day)) next
    hour <- as.integer(p[3])
    minute <- as.integer(p[4])
    second <- if (nzchar(p[5])) as.integer(p[5]) else 0L
    if (hour > 23 || minute > 59 || second > 60) next
    zone <- p[6]
    offset <- if (zone == "Z") {
      0
    } else {
      sign <- if (substr(zone, 1, 1) == "-") -1 else 1
      digits <- gsub(":", "", substring(zone, 2))
      hours <- as.integer(substr(digits, 1, 2))
      minutes <- if (nchar(digits) == 4) as.integer(substr(digits, 3, 4)) else 0L
      sign * (hours * 3600 + minutes * 60)
    }
    clock <- as.POSIXct(paste(p[2], sprintf("%02d:%02d:%02d", hour, minute,
                                            second)), tz = "UTC")
    utc[i] <- clock - offset
    local[i] <- day
  }
  list(utc = utc, local = local)
}

#' Add the time columns to OBIS records
#'
#' `date_start` and `date_end` are the first and last day OBIS reads from a
#' record's `eventDate`, as calendar dates. `YEAR`, `MONTH` and `DAY` are set
#' only where the two agree, so a record dated to a month has no `DAY`. Where
#' `eventDate` is a single instant with a time zone, the four columns are the
#' UTC values instead. See the "What a record's date means here" section of
#' [accessOBIS()].
#'
#' @param records a data frame from [obis_records_frame()]
#' @return `records` with `date_start` and `date_end` as `Date`, and
#'   `date_precision`, `YEAR`, `MONTH`, `DAY` and `HOUR` added
#' @keywords internal
obis_time_columns <- function(records) {
  as_day <- function(ms) {
    as.Date(as.POSIXct(ms / 1000, origin = "1970-01-01", tz = "UTC"))
  }
  start <- as_day(records$date_start)
  end <- as_day(records$date_end)
  part <- function(d, f) as.integer(format(d, f))

  same_year <- !is.na(start) & !is.na(end) &
    part(start, "%Y") == part(end, "%Y")
  same_month <- same_year & part(start, "%m") == part(end, "%m")
  same_day <- same_month & start == end

  year <- ifelse(same_year, part(start, "%Y"), NA_integer_)
  month <- ifelse(same_month, part(start, "%m"), NA_integer_)
  day <- ifelse(same_day, part(start, "%d"), NA_integer_)
  hour <- rep(NA_integer_, nrow(records))
  precision <- ifelse(same_day, "day",
                      ifelse(same_month, "month",
                             ifelse(same_year, "year", "range")))

  # An instant is trusted only where its calendar date as written is the day
  # OBIS assigned the record, so the two readings of eventDate agree.
  instant <- obis_parse_instant(records$eventDate %||%
                                  rep(NA_character_, nrow(records)))
  timed <- !is.na(instant$utc) & same_day & instant$local == start
  timed[is.na(timed)] <- FALSE
  if (any(timed)) {
    utc <- instant$utc[timed]
    year[timed] <- as.integer(format(utc, "%Y", tz = "UTC"))
    month[timed] <- as.integer(format(utc, "%m", tz = "UTC"))
    day[timed] <- as.integer(format(utc, "%d", tz = "UTC"))
    hour[timed] <- as.integer(format(utc, "%H", tz = "UTC"))
    precision[timed] <- "hour"
  }

  records$date_start <- start
  records$date_end <- end
  records$date_precision <- precision
  records$YEAR <- as.integer(year)
  records$MONTH <- as.integer(month)
  records$DAY <- as.integer(day)
  records$HOUR <- as.integer(hour)
  records
}

#' Turn cached OBIS queries into the object a fetch returns
#'
#' Applies the period filter, merges records matched by more than one taxon,
#' reports what was empty or removed, and builds the `sf` object. Separate from
#' [accessOBIS()] so a call answered entirely from the cache builds exactly the
#' same object as the one that downloaded it.
#'
#' @param entries list of cached query results, from [obis_fetch_period()]
#' @param work data frame of `taxon` and `period` indices, one row per entry
#' @param taxa list of the requested taxa
#' @param periods data frame of `start` and `end`
#' @return <sf object>, stamped with its source
#' @keywords internal
obis_assemble <- function(entries, work, taxa, periods) {
  outside <- 0L
  frames <- lapply(seq_along(entries), function(i) {
    records <- entries[[i]]$records
    if (nrow(records) == 0) return(NULL)
    records <- obis_time_columns(records)
    period <- periods[work$period[i], ]
    # OBIS's date filter returns some records whose range reaches outside the
    # period (see "Which records a period returns" in ?accessOBIS).
    inside <- !is.na(records$date_start) & !is.na(records$date_end) &
      records$date_start >= period$start & records$date_end <= period$end
    outside <<- outside + sum(!inside)
    records <- records[inside, , drop = FALSE]
    if (nrow(records) == 0) return(NULL)
    records$taxon_requested <- as.character(taxa[[work$taxon[i]]])
    records
  })

  if (outside > 0) {
    message(outside, " record(s) OBIS returned are dated by a range reaching ",
            "outside the requested period, and were removed.")
  }

  found <- vapply(seq_along(taxa), function(t) {
    any(vapply(frames[work$taxon == t], function(f) !is.null(f), logical(1)))
  }, logical(1))
  span <- paste0(format(min(periods$start)), " to ", format(max(periods$end)))
  if (!any(found)) {
    stop("OBIS holds no records of ",
         paste(vapply(taxa, obis_taxon_label, character(1)), collapse = ", "),
         " in the bounding box from ", span, ".\nThe query ran and ",
         "returned nothing; this is OBIS's answer, not a failed download.",
         call. = FALSE)
  }
  if (!all(found)) {
    warning("OBIS holds no records of ",
            paste(vapply(taxa[!found], obis_taxon_label, character(1)),
                  collapse = ", "),
            " in the bounding box from ", span, ".", call. = FALSE)
  }

  records <- dplyr::bind_rows(frames)

  # A record reached through two requested taxa (a genus and one of its
  # species) is one observation, so it is kept once, naming both.
  repeated <- duplicated(records$id)
  if (any(repeated)) {
    requested <- tapply(records$taxon_requested, records$id,
                        function(t) paste(unique(t), collapse = "; "))
    records <- records[!repeated, , drop = FALSE]
    records$taxon_requested <- unname(requested[records$id])
    message(sum(repeated), " record(s) matched more than one requested taxon ",
            "and are returned once; taxon_requested lists each.")
  }

  undated <- sum(is.na(records$DAY))
  if (undated > 0) {
    message(undated, " of ", nrow(records), " record(s) are dated only to a ",
            "month, a year or a range, so DAY is NA;\nmatchData() at daily ",
            "resolution leaves them unmatched. See date_precision.")
  }
  on_land <- sum(grepl("(^|,)on_land(,|$)", records$flags))
  if (on_land > 0) {
    message(on_land, " record(s) are flagged on_land by OBIS quality control ",
            "and are kept; see the flags column.")
  }

  records <- records[!is.na(records$decimalLongitude) &
                       !is.na(records$decimalLatitude), , drop = FALSE]
  front <- c("id", "scientificName", "aphiaID", "taxon_requested")
  time <- c("eventDate", "date_start", "date_end", "date_precision",
            time_columns())
  ordered <- c(front, setdiff(names(records), c(front, time)), time)
  records <- records[, ordered, drop = FALSE]
  rownames(records) <- NULL

  out <- sf::st_as_sf(records, coords = c("decimalLongitude", "decimalLatitude"),
                      crs = sf::st_crs(4326))
  retrieved <- do.call(c, lapply(entries, function(e) e$retrieved))
  attr(out, "obis_retrieved") <- range(as.Date(retrieved))
  stamp_source(out, "obis", "v3")
}
