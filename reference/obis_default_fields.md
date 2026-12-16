# The OBIS record fields returned by default

`id` is needed for paging, and `decimalLongitude`, `decimalLatitude`,
`date_start` and `date_end` for the geometry and the time columns. The
rest are what is needed to judge and cite a record. OBIS also attaches
its own environmental lookups (`sst`, `sss`, `bathymetry`) to each
record; those are left out, since a lower-case `sst` beside a matched
`SST` from another source invites the two to be confused.

## Usage

``` r
obis_default_fields()
```

## Value

field names
