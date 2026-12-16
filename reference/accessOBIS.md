# Access species occurrence records from OBIS

Downloads occurrence records from the Ocean Biodiversity Information
System (OBIS) and returns them as an `sf` point object with `YEAR`,
`MONTH`, `DAY` and `HOUR` columns, ready to pass to
[`matchData()`](https://camilleross.org/datamatch/reference/matchData.md)
as `dat`.

## Usage

``` r
accessOBIS(
  taxa,
  years = NULL,
  months = NULL,
  bounding_box,
  dates = NULL,
  absences = FALSE,
  fields = NULL,
  overwrite = FALSE
)
```

## Arguments

- taxa:

  scientific names (character) or WoRMS AphiaIDs (numeric) to request.
  Each is queried separately.

- years:

  years to read. Required unless `dates` is given.

- months:

  months to read. Required unless `dates` is given.

- bounding_box:

  named list with `xmin`, `xmax`, `ymin`, `ymax` in degrees, longitudes
  negative west, or an `sf`/`sfc` object, whose bounding box is taken in
  WGS84. A box crossing the antimeridian is refused.

- dates:

  the exact dates to read, as `YYYYMMDD` strings, `YYYY-MM-DD` strings,
  or `Date` objects

- absences:

  include absence records, which OBIS leaves out by default

- fields:

  further OBIS record fields to return, beyond the default set, such as
  `"recordedBy"` or `"samplingProtocol"`. Returned as text.

- overwrite:

  download again periods already cached

## Value

one row per occurrence record, in WGS84, with the OBIS fields `id`,
`occurrenceID`, `scientificName`, `aphiaID`, `occurrenceStatus`,
`absence`, `basisOfRecord`, `eventDate`, `individualCount`, `depth`,
`minimumDepthInMeters`, `maximumDepthInMeters`,
`coordinateUncertaintyInMeters`, `dataset_id`, `datasetName`,
`institutionCode`, `license` and `flags`; `date_start` and `date_end` as
dates; `date_precision`; `taxon_requested`; and `YEAR`, `MONTH`, `DAY`
and `HOUR`.

## The observations side, not a covariate

Every other access function returns a covariate grid, which goes to
[`matchData()`](https://camilleross.org/datamatch/reference/matchData.md)
as `source`. This one returns observations, which go as `dat`:

    calanus <- accessOBIS("Calanus finmarchicus", years = 2010, months = 1:12,
                          bounding_box = bb)
    env <- accessCopernicus(vars = "SST", years = 2010, months = 1:12,
                            bounding_box = bb)
    matched <- matchData(calanus, env)

The arguments are in the same order as the other access functions, with
`taxa` in the place of `vars`.

## What a record's date means here

An OBIS record is dated by an `eventDate` that may be an instant, a day,
a month, a year or a range. `YEAR`, `MONTH` and `DAY` are filled only to
the precision the record actually has: a record dated `2005-06` gets
`YEAR` and `MONTH` and an `NA` `DAY`, and a record dated `2005` gets
`YEAR` alone. No day is invented.
[`matchData()`](https://camilleross.org/datamatch/reference/matchData.md)
keeps such a row, gives it `NA` for every matched column, and warns with
the count, so a daily match against month-precision records is visible
rather than silently wrong. The `date_precision` column says which case
each row is: `"hour"`, `"day"`, `"month"`, `"year"` or `"range"`.

`HOUR` is filled only when `eventDate` is a single instant with a stated
time zone (`Z` or an offset such as `+01`), and then `YEAR`, `MONTH`,
`DAY` and `HOUR` are all the UTC values, as the covariate grids are. A
time with no zone cannot be placed in UTC, so its `HOUR` is `NA` and its
date is the date as recorded.

## Which records a period returns

A record is returned when its whole date range lies inside a requested
period. OBIS's own date filter is looser: it returns a record dated only
to `2005` for a request covering the second half of 2005. Such records
are removed after download, and the count removed is reported in a
message.

`years` and `months` request whole months, and contiguous months are
requested as one period. `dates` requests single days, so a record dated
only to a month is never returned for a `dates` request.

## Taxa

A taxon is a scientific name, matched exactly against the World Register
of Marine Species (WoRMS), or a WoRMS AphiaID given as a number. A name
OBIS does not recognise is an error. A taxon includes every taxon below
it, so `"Calanus"` returns records of each *Calanus* species; the
`scientificName` column gives the name each record was identified to,
and `taxon_requested` the name or AphiaID it was requested under. A
record matched by more than one requested taxon is returned once, with
each requested taxon listed in `taxon_requested`.

## When nothing is found

A query that matches no records is reported by name. When every
requested taxon returns nothing the call is an error; when only some do,
a warning names them. An empty result is an answer from OBIS, not a
failed download. A failed download is always an error: a period missing
from the result would look the same as a period with no records.

## Absences, quality flags and depth

OBIS leaves absence records out of a query unless asked.
`absences = TRUE` includes them, and `occurrenceStatus` and `absence`
say which rows are which. Records OBIS has flagged in quality control
are kept; the `flags` column lists the flags, comma-separated, and the
number flagged `on_land` is reported, since
[`matchData()`](https://camilleross.org/datamatch/reference/matchData.md)
joins every row to its nearest grid cell however far away that is.
`depth`, `minimumDepthInMeters` and `maximumDepthInMeters` are the
sampling depth as recorded; nothing is matched on depth.

## Caching

Each taxon and period is cached under the datamatch cache, as for every
other source, so a repeated call does not query OBIS again. OBIS grows
as datasets are published and revised, so a cached result is OBIS as it
was on the day it was downloaded. The `obis_retrieved` attribute of the
result gives that date range; `overwrite = TRUE` downloads again.

## What to cite

OBIS asks for a general citation and a citation of each dataset used
(<https://manual.obis.org/citing.html>). The general citation is *OBIS
(YEAR) Ocean Biodiversity Information System. Intergovernmental
Oceanographic Commission of UNESCO. <https://obis.org>*. The
`dataset_id` column identifies each record's dataset, whose citation is
on its landing page at `https://obis.org/dataset/<dataset_id>`. Each
record carries its own `license`.

## See also

[`matchData()`](https://camilleross.org/datamatch/reference/matchData.md),
which takes the result as `dat`

## Examples

``` r
if (FALSE) { # \dontrun{
bb <- list(xmin = -70, xmax = -66, ymin = 41, ymax = 44)

calanus <- accessOBIS("Calanus finmarchicus", years = 2010, months = 6:8,
                      bounding_box = bb)
table(calanus$date_precision)

# By AphiaID, with absences
cod <- accessOBIS(126436, years = 2015, months = 1:12, bounding_box = bb,
                  absences = TRUE)

matched <- matchData(calanus, accessERDDAP(vars = "SST", years = 2010,
                                           months = 6:8, bounding_box = bb))
} # }
```
