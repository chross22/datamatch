# Turn cached OBIS queries into the object a fetch returns

Applies the period filter, merges records matched by more than one
taxon, reports what was empty or removed, and builds the `sf` object.
Separate from
[`accessOBIS()`](https://camilleross.org/datamatch/reference/accessOBIS.md)
so a call answered entirely from the cache builds exactly the same
object as the one that downloaded it.

## Usage

``` r
obis_assemble(entries, work, taxa, periods)
```

## Arguments

- entries:

  list of cached query results, from
  [`obis_fetch_period()`](https://camilleross.org/datamatch/reference/obis_fetch_period.md)

- work:

  data frame of `taxon` and `period` indices, one row per entry

- taxa:

  list of the requested taxa

- periods:

  data frame of `start` and `end`

## Value

, stamped with its source
