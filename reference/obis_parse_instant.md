# Read a single instant, with its time zone, from an OBIS `eventDate`

Accepts `YYYY-MM-DD hh:mm[:ss[.fff]]` with a `T` or a space before the
time, followed by `Z` or an offset written `+hh`, `+hhmm` or `+hh:mm`.
Anything else, including a time with no zone and every kind of range,
gives `NA`: without a zone the instant cannot be placed in UTC.

## Usage

``` r
obis_parse_instant(x)
```

## Arguments

- x:

  `eventDate` values

## Value

a list with `utc`, the instant in UTC as `POSIXct`, and `local`, the
calendar date as written, as `Date`; both `NA` where `x` is not an
instant with a zone
