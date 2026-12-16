# Download every record of one taxon in one period

Pages through `/occurrence` with `after`, the `id` of the last record of
the previous page, which is how the OBIS API pages a result past the
first 10,000 records. The number of records received is checked against
the total OBIS reported, and a shortfall is an error rather than a
smaller result.

## Usage

``` r
obis_fetch_period(taxon, start, end, wkt, fields, absences, page_size = 10000L)
```

## Arguments

- taxon:

  a scientific name or an AphiaID

- start, end:

  the period

- wkt:

  the polygon, from
  [`obis_wkt()`](https://camilleross.org/datamatch/reference/obis_wkt.md)

- fields:

  the fields to return

- absences:

  include absence records

- page_size:

  records per page

## Value

a list with `records` (a data frame), `total`, `query` and `retrieved`
