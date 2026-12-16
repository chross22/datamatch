# Add the time columns to OBIS records

`date_start` and `date_end` are the first and last day OBIS reads from a
record's `eventDate`, as calendar dates. `YEAR`, `MONTH` and `DAY` are
set only where the two agree, so a record dated to a month has no `DAY`.
Where `eventDate` is a single instant with a time zone, the four columns
are the UTC values instead. See the "What a record's date means here"
section of
[`accessOBIS()`](https://camilleross.org/datamatch/reference/accessOBIS.md).

## Usage

``` r
obis_time_columns(records)
```

## Arguments

- records:

  a data frame from
  [`obis_records_frame()`](https://camilleross.org/datamatch/reference/obis_records_frame.md)

## Value

`records` with `date_start` and `date_end` as `Date`, and
`date_precision`, `YEAR`, `MONTH`, `DAY` and `HOUR` added
