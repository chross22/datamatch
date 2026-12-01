# Build the griddap request for one day in a box

A griddap range is written `(start):(stop)` in the order the axis is
stored. ERDDAP 2.x servers accept a south-to-north range on a
north-to-south axis and reverse it, but older ones refuse it, so the
latitude range is written in the dataset's own order when
`spec$latitude_descending` is `TRUE`. When the order is unknown (`NA`,
or a hand-built spec without the field) the range is written south to
north, which is right for an ascending axis.

## Usage

``` r
erddap_query(spec, vars, day, bounding_box)
```

## Arguments

- spec:

  one entry of
  [`erddap_datasets()`](https://camilleross.org/datamatch/reference/erddap_datasets.md)

- vars:

  catalog names to read

- day:

  the day to read

- bounding_box:

  the box, negative west

## Value

the request URL

## Details

The rows read back are labelled from the latitude axis in the returned
file, so the order of the request does not change which value lands
where.
