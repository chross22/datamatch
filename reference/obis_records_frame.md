# Turn one page of OBIS results into a data frame with fixed columns

A field absent from every record of a page is absent from the JSON, so
the columns are filled in here: every page then has the same columns
with the same types, whatever it happened to contain.

## Usage

``` r
obis_records_frame(results, fields)
```

## Arguments

- results:

  the `results` element of a parsed response

- fields:

  the fields requested

## Value

a data frame with one column per field
