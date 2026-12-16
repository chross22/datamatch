# What to cite

datamatch fetches from seven sources, and every one is somebody else’s
work. The obligation to cite travels with the data rather than with this
package. **Cite whichever products you actually fetched from.** Several
catalogs carry their references at runtime:

``` r

fvcom_archives()$GOM3$reference
hycom_archives()$GLBv53X$reference
ccmp_versions()$`v03.1`$reference
index_dictionary()          # carries the climate index references
```

## Copernicus Marine Service

[Copernicus asks for a specific
form](https://help.marine.copernicus.eu/en/articles/4444611-citing-copernicus-marine-products-and-services),
including the access date:

> *Product Title*. E.U. Copernicus Marine Service Information (CMEMS).
> Marine Data Store (MDS). DOI: 10.48670/moi-xxxxx (Accessed on DD MMM
> YYYY)

Reanalysis products, used by default:

| Product | Supplies | DOI |
|----|----|----|
| Global Ocean Physics Reanalysis (GLORYS12V1) | `SST`, `SSS`, `BOTT`, `BOTS`, `UO`, `VO`, `SSH`, `MLD`, `SIC` | [10.48670/moi-00021](https://doi.org/10.48670/moi-00021) |
| Global Ocean Biogeochemistry Hindcast | `CHL_MODEL`, `NPP_MODEL`, `NO3`, `PO4`, `O2`, `PH` | [10.48670/moi-00019](https://doi.org/10.48670/moi-00019) |
| Global Ocean Colour (Copernicus-GlobColour) | satellite `CHL`, `PP`, `DIATO`, `DINO` | [10.48670/moi-00281](https://doi.org/10.48670/moi-00281) |
| Global Ocean Monthly Mean Sea Surface Wind and Stress | `WSPD`, `UWND`, `VWND`, `TAUX`, `TAUY`, `TAU` | [10.48670/moi-00181](https://doi.org/10.48670/moi-00181) |
| Global Ocean Hourly Reprocessed Sea Surface Wind and Stress | the same, with `frequency = "hourly"` | [10.48670/moi-00185](https://doi.org/10.48670/moi-00185) |

`BOTS` is derived from GLORYS’s salinity field rather than published by
it, so it carries that product’s citation like any other variable taken
from it.

The two wind products are separate records with separate DOIs. A study
using monthly wind cites the first; one using hourly wind, or a daily
field aggregated from it, cites the second.

Analysis-and-forecast products, used with `mode = "forecast"`:

| Product | DOI |
|----|----|
| Global Ocean Physics Analysis and Forecast | [10.48670/moi-00016](https://doi.org/10.48670/moi-00016) |
| Global Ocean Biogeochemistry Analysis and Forecast | [10.48670/moi-00015](https://doi.org/10.48670/moi-00015) |

[`variable_dataset()`](https://camilleross.org/datamatch/reference/variable_dataset.md)
says which product a variable came from, so only the ones you used need
citing. Downloads go through the [Copernicus Marine
Toolbox](https://toolbox-docs.marine.copernicus.eu/), which publishes no
DOI of its own — cite the products.

## Ocean and wind models

- **FVCOM / NECOFS** — Chen C, Beardsley RC, Cowles G (2006). An
  unstructured grid, finite-volume coastal ocean model (FVCOM) system.
  *Oceanography* **19**(1):78–89.
  <https://doi.org/10.5670/oceanog.2006.92>

- **HYCOM / GOFS 3.1** — Chassignet EP, Hurlburt HE, Smedstad OM,
  Halliwell GR, Hogan PJ, Wallcraft AJ, Baraille R, Bleck R (2007). The
  HYCOM (HYbrid Coordinate Ocean Model) data assimilative system.
  *Journal of Marine Systems* **65**:60–83.
  <https://doi.org/10.1016/j.jmarsys.2005.09.016>

- **NOAA CEFI / MOM6-COBALT-NWA12** — Ross AC, Stock CA, Adcroft A,
  Curchitser E, Hallberg R, Harrison MJ, Hedstrom K, Zadeh N, Alexander
  M, Chen W, Drenkard EJ, du Pontavice H, Dussin R, Gomez F, John JG,
  Kang D, Lavoie D, Resplandy L, Roobaert A, Saba V, Shin S-I, Siedlecki
  S, Simkins J (2023). A high-resolution physical–biogeochemical model
  for marine resource applications in the northwest Atlantic
  (MOM6-COBALT-NWA12 v1.0). *Geoscientific Model Development*
  **16**:6943–6985. <https://doi.org/10.5194/gmd-16-6943-2023>

  The paper is the model; the data is separately owed an
  acknowledgement, in the form PSL asks for: *Data provided by the NOAA
  Physical Sciences Laboratory, Boulder, Colorado, USA, from
  <https://psl.noaa.gov/cefi_portal/>*. There is no separate data DOI.

  **Say which release** —
  [`source_of()`](https://camilleross.org/datamatch/reference/source_of.md)
  records it, as `cefi:NWA12-hindcast-r20250715`. Releases extend and
  revise the record, so two results from different releases are not the
  same numbers. For a forecast, say which initialisation and ensemble
  member as well.

- **CCMP** — Mears C, Lee T, Ricciardulli L, Wang X, Wentz F (2022).
  Improving the Accuracy of the Cross-Calibrated Multi-Platform (CCMP)
  Ocean Vector Winds. *Remote Sensing* **14**(17):4230.
  <https://doi.org/10.3390/rs14174230>

- **MUR** — Chin TM, Vazquez-Cuervo J, Armstrong EM (2017). A
  multi-scale high-resolution analysis of global sea surface
  temperature. *Remote Sensing of Environment* **200**:154–169.
  <https://doi.org/10.1016/j.rse.2017.07.029>

- **VIIRS gap-filled chlorophyll** — Liu X, Wang M (2018). Gap filling
  of missing data for VIIRS global ocean color products using the DINEOF
  method. *IEEE Transactions on Geoscience and Remote Sensing*
  **56**:4464–4476. <https://doi.org/10.1109/TGRS.2018.2820423>

- **NASA OB.DAAC** — **two citations are owed, not one.** The mission
  paper below describes the instrument; the *data* has a DOI of its own,
  under the `10.5067` prefix, minted per mission, per suite and per
  reprocessing — for example
  [10.5067/AQUA/MODIS/L3M/CHL/2022](https://doi.org/10.5067/AQUA/MODIS/L3M/CHL/2022)
  for Aqua MODIS chlorophyll.

  The trailing version is not predictable from the suite: for Aqua MODIS
  the `PAR` DOI ending 2022 resolves where the `SST` one ending 2019
  does not, and a reprocessing changes it. So this package points at the
  DOI rather than shipping a table of them that would go stale silently
  — look yours up at <https://www.earthdata.nasa.gov/centers/ob-daac>
  and cite it alongside the mission.
  [`obdaac_sensors()`](https://camilleross.org/datamatch/reference/obdaac_sensors.md)
  carries the mission papers at runtime, and
  [`source_of()`](https://camilleross.org/datamatch/reference/source_of.md)
  records which sensor answered, as `obdaac:MODISA-4km`.

  - *SeaWiFS* — McClain CR, Feldman GC, Hooker SB (2004). An overview of
    the SeaWiFS project and strategies for producing a climate research
    quality global ocean bio-optical time series. *Deep-Sea Research II*
    **51**:5–42. <https://doi.org/10.1016/j.dsr2.2003.11.001>
  - *MODIS* — Esaias WE, Abbott MR, Barton I, Brown OB, Campbell JW,
    Carder KL, Clark DK, Evans RH, Hoge FE, Gordon HR, Balch WM,
    Letelier R, Minnett PJ (1998). An overview of MODIS capabilities for
    ocean science observations. *IEEE Transactions on Geoscience and
    Remote Sensing* **36**:1250–1265.
    <https://doi.org/10.1109/36.701076>
  - *VIIRS* — Wang M, Liu X, Tan L, Jiang L, Son S, Shi W, Rausch K,
    Voss K (2013). Impacts of VIIRS SDR performance on ocean color
    products. *Journal of Geophysical Research: Atmospheres*
    **118**:10347–10360. <https://doi.org/10.1002/jgrd.50793>

Say which archive as well as which model — a value from the HYCOM
reanalysis and one from an operational experiment are not the same run,
and
[`source_of()`](https://camilleross.org/datamatch/reference/source_of.md)
records exactly that.

## Biological observations

- **OBIS** — OBIS asks for a general citation and a citation of every
  dataset used (<https://manual.obis.org/citing.html>). The general
  citation is: OBIS (YEAR) *Ocean Biodiversity Information System*.
  Intergovernmental Oceanographic Commission of UNESCO.
  <https://obis.org>. Each record’s `dataset_id` names its dataset,
  whose citation is on its landing page at
  `https://obis.org/dataset/<dataset_id>`; `unique(x$dataset_id)` lists
  the datasets a fetch used. OBIS can also mint a DOI for the set of
  datasets in a subset (<https://obis.org/doi/>). Each record carries
  its own `license`.

  The system itself is described in Grassle JF (2000). The Ocean
  Biogeographic Information System (OBIS): an on-line, worldwide atlas
  for accessing, modeling and mapping marine biological data in a
  multidimensional geographic context. *Oceanography* **13**(3):5–7.
  <https://doi.org/10.5670/oceanog.2000.01>

## Seafloor terrain

- NOAA National Centers for Environmental Information (2022). *ETOPO
  2022 15 Arc-Second Global Relief Model*.
  <https://doi.org/10.25921/fd45-gt74>
- Pante E, Simon-Bouhet B, Irisson J (2025). *marmap: Import, Plot and
  Analyze Bathymetric and Topographic Data*.
  <https://doi.org/10.32614/CRAN.package.marmap>

[`fetch_bathymetry()`](https://camilleross.org/datamatch/reference/fetch_bathymetry.md)
requests the 60 arc-second bedrock grid (`ETOPO_2022_v1_60s_bed`)
through `marmap`.

## Climate indices

Two are the published output of specific work and **should be cited when
used**:

- **`LCR`** — Jutras M, Dufour CO, Mucci A, Talbot LC (2023).
  Large-scale control of the retroflection of the Labrador Current.
  *Nature Communications* **14**:2623.
  <https://doi.org/10.1038/s41467-023-38321-y>

- **`AMOC`** — Moat BI, Smeed DA, Rayner D, Johns WE, Smith R, Volkov D,
  Elipot S, Petit T, Kajtar J, Baringer MO, Collins J (2026). *Atlantic
  meridional overturning circulation observed by the RAPID-MOCHA-WBTS
  array at 26°N from 2004 to 2024 (v2024.1a)*. British Oceanographic
  Data Centre, NERC, UK.
  <https://doi.org/10.5285/48d0bf43-0598-ceb2-e063-7086abc062f1>

  BODC mints a new DOI for each release and retires the old one, so this
  changes when RAPID publishes a new version.
  [`index_dictionary()`](https://camilleross.org/datamatch/reference/index_dictionary.md)
  carries the current reference.

The other four are operational products with no single paper behind
them. Credit the provider:

- **`NAO`**, **`AO`** — NOAA Climate Prediction Center.
  <https://www.cpc.ncep.noaa.gov/>
- **`AMO`**, **`PDO`** — NOAA Physical Sciences Laboratory.
  <https://psl.noaa.gov/data/climateindices/>

## Software this is built on

- Pebesma E, Bivand R (2023). *Spatial Data Science: With Applications
  in R*. Chapman and Hall/CRC. <https://doi.org/10.1201/9780429459016> —
  the `sf` reference
- Hijmans R, Brown A, Barbosa M (2026). *terra: Spatial Data Analysis*.
  <https://doi.org/10.32614/CRAN.package.terra>
- Pierce D (2025). *ncdf4: Interface to Unidata netCDF Format Data
  Files*. <https://doi.org/10.32614/CRAN.package.ncdf4> — needed for
  `AMOC`

`citation("datamatch")` gives this package’s own entry, and
[`citation()`](https://rdrr.io/r/utils/citation.html) works on any of
the above.

## Keeping these current

Citations go stale without anyone touching them. Data centres reissue a
DOI when a record is superseded and retire the old one, so a reference
that was correct when written stops resolving on its own. The `AMOC`
entry here has already been through that once, when BODC published a
newer RAPID release.

Two scheduled workflows watch for it, and open an issue rather than
editing anything, since choosing a replacement is a judgement about
which version to track:

- **Citation check**, quarterly, resolves every DOI cited in the README,
  the catalogs, and `NEWS.md`.
- **Copernicus catalog check**, monthly, compares the variable catalog
  against the live Copernicus catalogue, since dataset identifiers are
  revised too.

Both run on demand from the Actions tab, and locally:

``` r

# from the package root
system("Rscript inst/scripts/check_citations.R")
system("Rscript inst/scripts/check_catalog.R")
```
