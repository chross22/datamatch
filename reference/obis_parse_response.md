# Parse the text of an OBIS response

Kept apart from the request so the parsing can be tested without a
network.

## Usage

``` r
obis_parse_response(text, url, taxon = NULL)
```

## Arguments

- text:

  the response body

- url:

  the request

- taxon:

  the taxon requested, for the message

## Value

the parsed body, a list with `total` and `results`
