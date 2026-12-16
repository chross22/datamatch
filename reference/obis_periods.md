# Group requested days into contiguous periods

Each period becomes one OBIS query, so a run of consecutive days, or of
consecutive whole months, costs one query rather than one per day.

## Usage

``` r
obis_periods(days)
```

## Arguments

- days:

  sorted, unique days

## Value

a data frame with `start` and `end` columns, one row per period
