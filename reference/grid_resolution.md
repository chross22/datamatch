# Grid resolution of an environmental data object

Read off the coordinates actually present, as the median spacing between
neighbouring cell centres in each direction. The median rather than the
mean so that a single missing row or column does not shift the answer.

## Usage

``` r
grid_resolution(env_dat)
```

## Arguments

- env_dat:

  an `sf` POINT object from any access function -
  [`accessCopernicus()`](https://camilleross.org/datamatch/reference/accessCopernicus.md),
  [`accessFVCOM()`](https://camilleross.org/datamatch/reference/accessFVCOM.md),
  [`accessHYCOM()`](https://camilleross.org/datamatch/reference/accessHYCOM.md),
  [`accessCCMP()`](https://camilleross.org/datamatch/reference/accessCCMP.md)
  or
  [`accessERDDAP()`](https://camilleross.org/datamatch/reference/accessERDDAP.md)

## Value

named numeric vector `c(x = , y = )` in the units of the object's CRS,
degrees for every access function here. `NA` in a direction with only
one distinct coordinate, and meaningless on an unstructured FVCOM mesh,
which has no regular spacing to report.

## Details

Coordinates closer together than a millionth of the grid's extent, or
than about 1.5e-8 of their own magnitude, are taken as one. A grid that
has been reprojected and back carries rounding jitter of around 1e-9
degrees, depending on the PROJ build. Each row then held several
near-identical values, the median spacing came out near zero, and the
grid was refused as finer than any source.

Useful on its own for deciding which way to resample: compare two
products and the coarser one is the one to bring the other onto, or not,
depending on which trade-off you want. See
[`upscale_grid()`](https://camilleross.org/datamatch/reference/upscale_grid.md)
for what that choice costs.

## See also

[`upscale_grid()`](https://camilleross.org/datamatch/reference/upscale_grid.md),
[`downscale_grid()`](https://camilleross.org/datamatch/reference/downscale_grid.md)

## Examples

``` r
if (FALSE) { # \dontrun{
grid_resolution(env)          # x 0.083  y 0.083
} # }
```
