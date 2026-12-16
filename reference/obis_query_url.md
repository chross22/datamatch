# Build one OBIS occurrence request

Build one OBIS occurrence request

## Usage

``` r
obis_query_url(
  taxon,
  start,
  end,
  wkt,
  fields,
  absences,
  after = NULL,
  size = 10000L
)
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

- after:

  the `id` of the last record of the previous page, or `NULL` for the
  first page

- size:

  records per page; OBIS allows at most 10,000

## Value

the request URL
