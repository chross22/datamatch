# Find out which way an ERDDAP dataset's latitude axis is stored

The `.das` gives the latitude range but not its order, so the first and
last values of the axis are read, one value each.
[`erddap_query()`](https://camilleross.org/datamatch/reference/erddap_query.md)
uses the answer to write the latitude range in storage order.

## Usage

``` r
erddap_latitude_descending(server, dataset_id)
```

## Arguments

- server, dataset_id:

  the ERDDAP server and dataset

## Value

`TRUE` when latitude is stored north to south, `FALSE` when south to
north, `NA` when the axis could not be read
