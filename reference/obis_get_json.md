# Read one OBIS response

OBIS reports some failures in the body of a successful response, as an
`error` field beside an empty result, rather than by status code. An
unknown name is one of them (`NAME_NOT_FOUND`), and is raised as a
condition of its own class so the caller can stop on it at once. Any
other `error` is raised too, rather than being read as a query that
matched nothing.

## Usage

``` r
obis_get_json(url, taxon = NULL)
```

## Arguments

- url:

  the request

- taxon:

  the taxon requested, for the message

## Value

the parsed body, a list with `total` and `results`
