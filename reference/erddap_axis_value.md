# Read one value of a griddap axis

Read one value of a griddap axis

## Usage

``` r
erddap_axis_value(server, dataset_id, axis, index)
```

## Arguments

- server, dataset_id:

  the ERDDAP server and dataset

- axis:

  the axis name

- index:

  the griddap index, such as `"0"` or `"last"`

## Value

the value, or `NA` when it could not be read
