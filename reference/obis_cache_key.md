# A cache key for one OBIS query

An MD5 digest of the query description, taken with
[`tools::md5sum()`](https://rdrr.io/r/tools/md5sum.html) on a temporary
file because base R before 4.5 has no way to hash a string in memory.
See the comment in
[`accessOBIS()`](https://camilleross.org/datamatch/reference/accessOBIS.md)
on why
[`short_hash()`](https://camilleross.org/datamatch/reference/short_hash.md)
is not used.

## Usage

``` r
obis_cache_key(x)
```

## Arguments

- x:

  a description of the query

## Value

32 hexadecimal characters
