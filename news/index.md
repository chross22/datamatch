# Changelog

## datamatch 0.3.0

### New features

- **Two new sources:
  [`accessCEFI()`](https://camilleross.org/datamatch/reference/accessCEFI.md)
  and
  [`accessOBDAAC()`](https://camilleross.org/datamatch/reference/accessOBDAAC.md).**
  Seven sources now sit behind one interface. Each of the two is here
  for something the other five do not do.

  **NOAA CEFI**
  ([`accessCEFI()`](https://camilleross.org/datamatch/reference/accessCEFI.md))
  reads the Changing Ecosystems and Fisheries Initiative regional model.
  That is MOM6-COBALT, run for the Northwest Atlantic at a twelfth of a
  degree, 1993-2023. It is read over OPeNDAP from the NOAA Physical
  Sciences Laboratory with no account. It is the only source here
  carrying **coupled physics and biogeochemistry on one grid at one
  resolution**: `NO3`, `PO4`, `O2`, `PH`, `PCO2`, `PHYC`, `MESOZOO` and
  `BOTO2` beside `SST`, `SSS`, `BOTT`, `BOTS`, `SSH`, `MLD`, `SIC`, `UO`
  and `VO`. The Copernicus biogeochemical reanalysis is a quarter degree
  and a separate product. Pairing the two otherwise means regridding
  across a factor of three.

  CEFI also publishes sea-floor salinity outright. `BOTS` from CEFI
  needs none of the deepest-wet-level derivation GLORYS forces. No
  `BOTS_depth` is returned with it.
  [`cefi_archive()`](https://camilleross.org/datamatch/reference/cefi_archive.md)
  reaches the domains that do not ship: Northeast Pacific, Arctic,
  Pacific Islands and Great Lakes. It does for CEFI what
  [`fvcom_archive()`](https://camilleross.org/datamatch/reference/fvcom_archive.md)
  does for FVCOM.

  **NASA OB.DAAC**
  ([`accessOBDAAC()`](https://camilleross.org/datamatch/reference/accessOBDAAC.md))
  reads Level-3 mapped ocean colour from NASA’s Ocean Biology DAAC. What
  it adds over
  [`accessERDDAP()`](https://camilleross.org/datamatch/reference/accessERDDAP.md)
  is length. SeaWiFS begins in September 1997, followed by both MODIS
  instruments and all three VIIRS. The ERDDAP chlorophyll entries begin
  in 2012. Beyond `CHL` it carries `KD490`, `PAR`, `POC`, `PIC`, `SST`,
  `SST_NIGHT` and `NFLH`.

  This is the one source in the package needing an account.
  [`obdaac_credentials()`](https://camilleross.org/datamatch/reference/obdaac_credentials.md)
  documents both routes. An OB.DAAC appkey is one. A `~/.netrc` entry
  for `urs.earthdata.nasa.gov` is the other. The help page says where
  each is looked for.

- **[`accessOBIS()`](https://camilleross.org/datamatch/reference/accessOBIS.md)
  fetches species occurrence records from OBIS.** It is the first source
  of observations rather than covariates: the result is an `sf` point
  object to pass to
  [`matchData()`](https://camilleross.org/datamatch/reference/matchData.md)
  as `dat`. It takes `taxa` (WoRMS names or AphiaIDs) where the
  covariate sources take `vars`, and otherwise the same `years`,
  `months`, `bounding_box` and `dates`. It calls the OBIS v3 REST API
  directly and pages through results of any size. `jsonlite` is added to
  Suggests for it. `YEAR`, `MONTH` and `DAY` are filled only to the
  precision a record has, so a record dated to a month has an `NA` `DAY`
  rather than an invented one; `HOUR` is filled, in UTC, only where
  `eventDate` states its time zone. OBIS’s date filter returns some
  records whose date range reaches outside the request, and those are
  removed with a count. A taxon OBIS does not know is an error. A query
  that finds nothing is reported by name, and is an error when every
  taxon finds nothing. A failed request is always an error rather than a
  smaller result.

- **A failed Earthdata login is reported as one.** NASA answers an
  unauthenticated request with **HTTP 200 and the login page** rather
  than a

  401. A download that trusts the status code writes nine kilobytes of
       HTML into a file named `.nc`. The mistake then surfaces much
       later as a corrupt netCDF.
       [`accessOBDAAC()`](https://camilleross.org/datamatch/reference/accessOBDAAC.md)
       checks the first bytes for the netCDF signature instead. It names
       the credential as the cause and leaves nothing on disk.

- **CEFI forecasts are supported.** They also say that they are
  experimental. `experiment = "decadal_forecast"` warns on every call.
  It requires `init` and `member` rather than defaulting them. Neither
  has a defensible default. A decadal file is ten years from one
  January. There are sixty of them. Each holds ten ensemble members.
  Averaging those is a modelling decision this package will not make
  silently.
  [`source_of()`](https://camilleross.org/datamatch/reference/source_of.md)
  records both arguments, as
  `cefi:NWA12-decadal_forecast-r20250925-i198001-m01`.

- **A CEFI source tag names the release, not the alias.**
  `release = "latest"` is the default because a pinned release goes
  stale. It is a poor thing to record, though. Two runs a year apart
  would carry the same tag and different numbers. The tag is taken from
  the filename actually read. A fetch made with `"latest"` records
  `cefi:NWA12-hindcast-r20250715`.

- **Both new sources are described in the EML
  [`write_eml()`](https://camilleross.org/datamatch/reference/write_eml.md)
  writes.**
  [`known_variables()`](https://camilleross.org/datamatch/reference/known_variables.md)
  gathers labels and units from every source catalog. A catalog missing
  from it is silent. The source still fetches and still joins. It then
  produces a document in which its columns have no definition and no
  units. CEFI’s and OB.DAAC’s catalogs are now listed. A test checks
  that every catalog reaches it rather than only checking the units.

  Seven units came with them. Only `mol/m3` had a standard EML spelling.
  That is `molePerCubicMeter`, singular on both words where
  `milligramsPerCubicMeter` is plural on both. Only validation tells you
  that. The other six (`umol/kg`, `uatm`, `mol/m2`, `1/m`,
  `einstein/m2/day`, `W/m2/um/sr`) are emitted as declared custom units.
  A test writes a table carrying all of them and validates it against
  the schema.

- **Both new sources are cited in the EML methods section.** The data is
  cited as well as the paper.
  [`source_reference()`](https://camilleross.org/datamatch/reference/source_reference.md)
  switches on the source family. A family with no branch returns `NA`.
  The methods section then names the source and cites nothing. That is
  the failure the section exists to prevent, arriving silently. A test
  now walks the families rather than trusting the list to stay complete.

  For CEFI the citation is the model paper plus the acknowledgement NOAA
  PSL asks for. The release is named. Releases revise the record. For
  OB.DAAC it is the mission paper plus a pointer to the dataset DOI.
  That pointer is a **separate obligation**. OB.DAAC mints one DOI per
  mission, suite and reprocessing. The version token cannot be
  constructed from the suite: Aqua MODIS `PAR/2022` resolves where
  `SST/2019` does not. A hard-coded table of them would be wrong at the
  next reprocessing, and wrong silently. The citation names the dataset
  and says where its DOI lives, as the Copernicus one already did.

### Bug fixes

These came out of a whole-package audit. Each has a regression test that
fails on the previous code.

- **PSL’s PDO missing months were read as data.** `pdo.data` marks a
  missing month `-9.90`. Only codes below -90 were recognised. September
  to December 2025 arrived as PDO = -9.9. The series looked current. The
  code declared at the foot of each PSL file is now honoured whatever
  its size.
  ***[`downscale_time()`](https://camilleross.org/datamatch/reference/downscale_time.md)
  invented months the source never covered.** Target steps crossed every
  year with every month. A November-to-February series produced January
  2010 and December 2011, extrapolated under `method = "linear"`.*
  **Cloud gaps never reached
  [`fill_satellite_gaps()`](https://camilleross.org/datamatch/reference/fill_satellite_gaps.md).**
  Copernicus reads dropped cells missing in every layer. Gaps are now
  kept. Cells empty at every requested step are still dropped as land.
  That includes a cell clouded on every requested date. Unfilled cells
  are labelled `"missing"` rather than `"satellite"`. \* **CCMP boxes
  crossing the prime meridian put values under the wrong longitudes.**
  Separately, **`ASPECT` pointed 180 degrees the wrong way**. It was
  computed on depth rather than on elevation. \* **FVCOM sub-daily
  caching had four faults.** Different boxes could share a cache file
  and return each other’s points. A single-file hourly
  [`fvcom_archive()`](https://camilleross.org/datamatch/reference/fvcom_archive.md)
  was stamped with every requested month. The current GOM7 month was
  never refreshed. `dates` returned whole months rather than the days
  named. \* **Copernicus forecast days were cached for good.** Days from
  today onward are no longer cached in forecast mode. \* **Resampling
  dropped provenance and the time step.**
  [`matchData()`](https://camilleross.org/datamatch/reference/matchData.md)
  wrote no `_source` columns. It could also read a single-month series
  as annual and match a January observation to July. A single
  non-January month across years now warns. \*
  **[`matchData()`](https://camilleross.org/datamatch/reference/matchData.md)
  had four joining faults.** A missing `YEAR` or `MONTH` in `dat` added
  all-missing rows; they are now kept unmatched, with a warning. A
  source’s own `CHL_source` was overwritten. Unmatched rows were still
  tagged with a source. Multi-archive sources left `.datamatch_source.1`
  behind. \* **`fetch_climate_index(url = )` returned the cached default
  file.** An override is cached under its own name. **CEFI time axes
  were assumed to be in days.** The unit is now read. Months or years
  are refused. \*
  **[`accessCopernicus()`](https://camilleross.org/datamatch/reference/accessCopernicus.md)
  passed unquoted arguments to the shell.** A cache path containing a
  space was split. A `dataset_id` containing `;` ran a second command.
  **The Earthdata `appkey` was printed in OB.DAAC download warnings.**
  It is now redacted. \* **Crashes fixed:** an `sf` bounding box in
  [`accessCopernicus()`](https://camilleross.org/datamatch/reference/accessCopernicus.md)
  and
  [`accessFVCOM()`](https://camilleross.org/datamatch/reference/accessFVCOM.md);
  a HYCOM box narrower than one grid step; an ERDDAP dataset with no
  time range; a third chained
  [`matchData()`](https://camilleross.org/datamatch/reference/matchData.md)
  of one variable; an empty `dat`; a regridding target in another CRS;
  [`plot_matched()`](https://camilleross.org/datamatch/reference/plot_matched.md)
  on constant values. A one-row or one-column grid is refused with a
  clear message. \* **Cache files are written whole or not at all.** A
  working file is renamed into place. An interrupted or concurrent fetch
  cannot leave a truncated file. NetCDF handles in HYCOM and FVCOM are
  closed when a read fails. \* **ERDDAP latitude ranges are requested in
  the order the axis is stored.** Both VIIRS chlorophyll products store
  latitude north to south. Requests were always written south to north.
  ERDDAP 2.x servers reverse such a range. The built-in datasets read
  correctly on them. Older servers refuse it. Each catalog entry now
  records `latitude_descending`.
  [`erddap_dataset()`](https://camilleross.org/datamatch/reference/erddap_dataset.md)
  reads the first and last latitude of a custom dataset to learn its
  order. \* **A reprojected target grid was refused as finer than the
  source** on Linux and Windows. Transforming a grid and back leaves
  coordinate jitter of about 1e-9 degrees on those PROJ builds.
  [`grid_resolution()`](https://camilleross.org/datamatch/reference/grid_resolution.md)
  read the near-duplicates as a spacing of ~5e-10. Gaps under a
  millionth of the grid’s extent are now ignored. So are gaps under
  about 1.5e-8 of the coordinates’ magnitude. This was the R-CMD-check
  failure on every platform but macOS. \* **CCMP days were cut off
  part-way on slower connections.** Each day is a 33 MB file.
  [`download.file()`](https://rdrr.io/r/utils/download.file.html) stops
  after 60 s by default. The fetch failed with “downloaded length … !=
  reported length”. The timeout is now raised to 600 s for the download,
  as the climate-index download already did. \* **The weekly source
  check no longer closes the drift issue when the check did not run.**
  It also counts an unreachable archive once per ISO week, ignoring
  total-outage runs.

- **[`ccmp_dictionary()`](https://camilleross.org/datamatch/reference/ccmp_dictionary.md)
  and
  [`erddap_dictionary()`](https://camilleross.org/datamatch/reference/erddap_dictionary.md)
  no longer print as FVCOM.**
  [`print.datamatch_dictionary()`](https://camilleross.org/datamatch/reference/variable_dictionary.md)
  told the dictionaries apart by the absence of the Copernicus `product`
  column. Four of them lack it. Every non-Copernicus dictionary printed
  FVCOM’s header and FVCOM’s footer. A CCMP user was told about sigma
  layers and pointed at
  [`?accessFVCOM`](https://camilleross.org/datamatch/reference/accessFVCOM.md).
  Each dictionary now carries a tag saying which source it describes.
  Each prints its own header, its own explanation of the last column,
  and its own `Full descriptions:` line.

- **The weekly source check no longer reports drift that is not there.**
  It had filed the same issue every Monday since 2026-08-24 for two
  findings that came from the checker itself. It compared GOM7’s January
  2025 file against mesh sizes quoted for March 2025 onward, though the
  catalog marks that mesh as varying. It also required four variables
  that GOM7 declares it does not carry. Mesh sizes are now skipped where
  `mesh_varies` is set. Each archive is held to the variables it
  declares. An archive that will not open is retried. It counts as
  drifted only after three consecutive failed checks. The HYCOM server
  fails to open a different archive most weeks. The workflow now keeps
  one rolling issue, comments on it, and closes it when a run is clean.

### Documentation

- **The documentation site is served from
  `camilleross.org/datamatch/`.** Pages are published on that domain.
  The canonical links, sitemap entries and `og:url` tags named
  `chross22.github.io` instead, a hostname no visitor uses. A search
  engine read that as two URLs for every page. All of them now name
  where readers land. The `URL` field in `DESCRIPTION`, `CITATION.cff`
  and `.zenodo.json` names the same address. The site is themed to match
  the rest of camilleross.org.

- **The README and
  [`vignette("datamatch")`](https://camilleross.org/datamatch/articles/datamatch.md)
  were rewritten in plainer prose.** No argument, default or returned
  column changed. The worked example is the same example.

- **The data-citation pointers name a section that exists.**
  `CITATION.cff`, `inst/CITATION`, the
  [`accessCopernicus()`](https://camilleross.org/datamatch/reference/accessCopernicus.md)
  help page and
  [`vignette("datamatch")`](https://camilleross.org/datamatch/articles/datamatch.md)
  all sent readers to a References section of the README. The README has
  no such section. The data-product DOIs now have an article of their
  own,
  [`vignette("citing")`](https://camilleross.org/datamatch/articles/citing.md)
  (<https://camilleross.org/datamatch/articles/citing.html>), split out
  of
  [`vignette("sources")`](https://camilleross.org/datamatch/articles/sources.md).
  All four now point there. `citation("datamatch")` no longer prints
  doubled spaces in its header.

### Refusals worth knowing about

- **CEFI’s seasonal forecast and reforecast cannot be read.** They are
  refused with the reason rather than attempted. Those files carry a
  64-bit integer coordinate that DAP2 has no type for. The PSL server
  returns HTTP 500 to every OPeNDAP request for one. The DAP4 endpoint
  describes them and then reads them wrongly. It transposes start
  against count and crashes R with a bus error. A reader that segfaults
  the session is worse than no reader. The files download whole from the
  THREDDS `fileServer` endpoint and open correctly once local, at
  roughly 260 MB per variable per initialisation.

- **CEFI’s long-term projection and multi-decadal outlook have
  directories and no files.** The portal announces an experiment before
  its output is posted.
  [`cefi_archive()`](https://camilleross.org/datamatch/reference/cefi_archive.md)
  will read them when they appear.

- **OB.DAAC eight-day composites are refused.** They are the obvious
  answer to cloud gaps. But
  [`matchData()`](https://camilleross.org/datamatch/reference/matchData.md)
  joins on an hour, a day, a month or a year. An eight-day bin is none
  of those. Stamped as a day it would demand an observation fall on the
  bin’s first date. Nearly every row would go unmatched. Use
  `frequency = "monthly"`, or
  [`fill_satellite_gaps()`](https://camilleross.org/datamatch/reference/fill_satellite_gaps.md)
  on the daily field.

- **PACE is not among the OB.DAAC sensors.** Its standard Level-3 mapped
  catalog publishes no chlorophyll suite. Its filenames also carry a
  processing version that changes with each reprocessing and cannot be
  constructed. It can only be looked up, through a file search that
  accepts POST only. Hard-coding a version would work until the next
  reprocessing and then fail silently.

- **CEFI has no `PP`.** It writes `intpp`, production integrated over
  the water column in mol/m2/s. That is not the satellite `PP`’s
  volumetric rate in mg/m2/day. Giving them one name would make a
  nonsense of any comparison.

## datamatch 0.2.0

### Breaking changes

- **[`covariate_columns()`](https://camilleross.org/datamatch/reference/covariate_columns.md)
  now reports `<var>_source` columns.** They are provenance. They travel
  with the variable they describe rather than being left behind by it.
  Both resamplers were already written on that assumption.
  [`upscale_grid()`](https://camilleross.org/datamatch/reference/upscale_grid.md)
  and
  [`upscale_time()`](https://camilleross.org/datamatch/reference/upscale_time.md)
  carry a non-numeric column as a categorical, taking the commonest
  value when aggregating and the nearest or a step when interpolating.
  [`resolve_methods()`](https://camilleross.org/datamatch/reference/resolve_methods.md)
  says in as many words that “a source column riding along should not
  force the caller to enumerate every column”.

  [`covariate_columns()`](https://camilleross.org/datamatch/reference/covariate_columns.md)
  is the default `vars` for both. A source column never actually rode
  along. Regridding or retiming a gap-filled object dropped the record
  of which source each value came from, at the point it matters most.

  `<var>_depth` is still excluded. The mean of two depths is not the
  depth any value came from. The internal per-row source tag is excluded
  for the same reason.

  Callers relying on
  [`covariate_columns()`](https://camilleross.org/datamatch/reference/covariate_columns.md)
  to return only measurements should filter on
  [`is.numeric()`](https://rdrr.io/r/base/numeric.html), as
  [`plot_series()`](https://camilleross.org/datamatch/reference/plot_series.md)
  does.

- **[`accessCopernicus()`](https://camilleross.org/datamatch/reference/accessCopernicus.md)
  takes its arguments in the same order as the other four access
  functions.** It led with `product_id` and `dataset_id`.
  [`accessFVCOM()`](https://camilleross.org/datamatch/reference/accessFVCOM.md),
  [`accessHYCOM()`](https://camilleross.org/datamatch/reference/accessHYCOM.md),
  [`accessCCMP()`](https://camilleross.org/datamatch/reference/accessCCMP.md)
  and
  [`accessERDDAP()`](https://camilleross.org/datamatch/reference/accessERDDAP.md)
  all lead with `vars`. All five now open
  `vars, years, months, bounding_box, dates`, put `frequency` sixth
  where the source has more than one step, and end with `overwrite`. The
  source-specific arguments sit between. Swapping one access function
  for another is now a rename rather than a rewrite.

  Calls that name their arguments are unaffected. That is every example
  in the documentation, and every call in datamatch, taupatch, derivoce
  and msomgom. A call written positionally against the old order would
  now put a product identifier into `vars`. That would fetch nothing
  rather than fail. The case is caught at the call, with a message
  saying what changed.

  `product_id` and `dataset_id` can usually be dropped entirely. They
  are inferred from the variable names.

  A new test file pins the shared order. The five cannot drift apart
  again.

- **[`accessEnvDat()`](https://camilleross.org/datamatch/reference/accessEnvDat.md)
  is now
  [`accessCopernicus()`](https://camilleross.org/datamatch/reference/accessCopernicus.md).**
  The old name dates from when Copernicus was the only source. With
  five, “access environmental data” reads as though it fetches from all
  of them. It sat beside
  [`accessFVCOM()`](https://camilleross.org/datamatch/reference/accessFVCOM.md),
  [`accessHYCOM()`](https://camilleross.org/datamatch/reference/accessHYCOM.md),
  [`accessCCMP()`](https://camilleross.org/datamatch/reference/accessCCMP.md)
  and
  [`accessERDDAP()`](https://camilleross.org/datamatch/reference/accessERDDAP.md).
  Each of those says what it reads.

  [`accessEnvDat()`](https://camilleross.org/datamatch/reference/accessEnvDat.md)
  still works and warns. The reasoning is the same as for the
  `speciesDat`/`envDat` arguments in
  [`matchData()`](https://camilleross.org/datamatch/reference/matchData.md).
  taupatch and any script written against the old name keep working.
  Their authors find out that the name moved rather than discovering it
  when the alias is eventually removed. Nothing else changes. The
  arguments, the result and the `copernicus:` source tag are all as they
  were.

### New features

- **A date that has not happened yet is refused before anything is
  fetched.** All five access functions now check the requested days
  against today. They stop if any are past it. Previously a typo in a
  year, or a projection window that ran off the end of the record, cost
  a download attempt per day. The error then came from the server, about
  exceeding the dataset coordinates. It named neither the date nor the
  mistake.

  `mode = "forecast"` keeps its horizon. The analysis-and-forecast
  products run about ten days past today. Dates inside that are still
  fetched. The check is on the calendar rather than on what a given
  product has published yet. A reanalysis running months behind the
  present is a separate problem. The lag varies too much between
  products to guess at.

- **`accessHYCOM(archive = "continuous")` reads across the archives.**
  HYCOM reaches 1994 to September 2024. It does so only as a reanalysis
  followed by a chain of shorter operational experiments. Until now that
  meant one call per archive. `"continuous"` picks an archive per day:
  the reanalysis wherever it reaches, then the earliest-starting
  operational archive. A single call spans the record.

  It is opt-in. The default is unchanged. The seam is real. Crossing out
  of the reanalysis leaves one internally consistent hindcast for the
  model as it was running at the time. A step in a series across that
  date can be the change of run rather than a change in the ocean. The
  call warns once, naming the day it happens and the archives it used.

  **Provenance is recorded per row** for such a fetch, rather than once
  for the object. A value from the operational model never claims to be
  the reanalysis.
  [`source_of()`](https://camilleross.org/datamatch/reference/source_of.md)
  reports every run present.
  [`matchData()`](https://camilleross.org/datamatch/reference/matchData.md)
  carries the per-row tag into `<var>_source`. A continuous read that
  never leaves one archive is stamped once, as before.

- **The FVCOM mesh itself, through
  [`fvcom_mesh()`](https://camilleross.org/datamatch/reference/fvcom_mesh.md).**
  [`accessFVCOM()`](https://camilleross.org/datamatch/reference/accessFVCOM.md)
  returns values at points, nodes for scalars and element centroids for
  velocities. That is what matching needs. It is not the grid. Drawing
  it shows dots where the model has triangles.

  [`fvcom_mesh()`](https://camilleross.org/datamatch/reference/fvcom_mesh.md)
  reads the connectivity array a point fetch never touches. It returns
  the triangles as `POLYGON`s with `DEPTH` per cell. It carries no time
  dimension, being the grid. `what = "nodes"` and `"elements"` return
  the two point sets on their own.

  **[`plot_mesh()`](https://camilleross.org/datamatch/reference/plot_mesh.md)**
  draws it, bare or shaded by a covariate. Pass a fetch as `values` and
  the spatial join is done for you. That matters more than it sounds. A
  fetch is subset to the bounding box. Its row order says nothing about
  the mesh’s element numbering. Joining by position would silently
  mislabel every cell.

  Node values sit at triangle *corners* and element values at centroids.
  The join tests intersection rather than containment. A corner lies on
  the boundary between cells. Nothing contains it. Joining by
  containment returned no node values at all.

  A triangle is kept when any vertex is inside the box. The mesh covers
  what was asked for rather than stopping short of it. The edge is
  ragged by design. `GOM7` remeshes between months. `date` says which
  month’s mesh.

- **EML metadata, through
  [`write_eml()`](https://camilleross.org/datamatch/reference/write_eml.md).**
  Writes an Ecological Metadata Language document for a matched table.
  That is the standard EDI, LTER and DataONE expect alongside a
  deposited dataset.

  Most of it comes from the data. The bounding box and date range are
  read from the object. An attribute is written for every column with
  its definition, units and measurement scale taken from whichever
  source catalog defines that name. This package’s own conventions are
  described too. The time columns, `LON`/`LAT` and the `_source` and
  `_depth` columns are not left as bare names.

  The methods section is the part worth having.
  [`matchData()`](https://camilleross.org/datamatch/reference/matchData.md)
  records `<var>_source` on every join. A table with several sources
  chained onto it produces a methods statement naming each and a
  citation for each. These are assembled from the source catalogs rather
  than by hand. That is the most tedious part of depositing a derived
  dataset and the easiest to get wrong.

  One thing would otherwise fail at submission rather than at write
  time. EML validates units against a fixed vocabulary. **`PSU` and
  `N/m2` are not in it**. Those are salinity and wind stress, two core
  variables here. Both are written as custom units and declared in the
  document’s own `unitList`. Which names are valid was settled by
  validating documents against the schema rather than by reading a list.
  `milligramsPerCubicMeter` is accepted and `milligramPerCubicMeter` is
  not.
  [`write_eml()`](https://camilleross.org/datamatch/reference/write_eml.md)
  validates before returning. An invalid document is an error rather
  than a rejection later.

  Needs `emld`, a new `Suggests`.

- **MUR and VIIRS, through
  [`accessERDDAP()`](https://camilleross.org/datamatch/reference/accessERDDAP.md).**
  Satellite SST and chlorophyll from NOAA’s ERDDAP servers. `MUR`
  (0.01°, daily, 2002-06 onward) is for SST, and `VIIRSCHL` /
  `VIIRSCHL2018` for chlorophyll. MUR is by a wide margin the finest
  field the package can reach, about 1 km against 9 km for the physics
  reanalysis.

  **No account is needed.** The same products at PO.DAAC require an
  Earthdata login. ERDDAP serves them openly and subsets server-side.
  There are no credentials for this package to handle or for the user to
  configure. That is why this route was chosen.

  Three things the documentation is explicit about. A satellite SST is
  the *foundation* temperature, below the daily warming layer, where a
  model `SST` is its topmost level. They differ by a degree or more on a
  calm sunny day. Both arrive in a column called `SST`. MUR is gap-free
  by construction, being an analysis. `SST_ERROR` is where the
  interpolation shows up. And there is **no global VIIRS SST**. The
  VIIRS SST on these servers covers the US West Coast only. MUR is a
  blend taking VIIRS among its inputs. It is the SST to use instead.

  As with FVCOM, the backend is general rather than a fixed list.
  `erddap_dataset(server, dataset_id)` describes any of the thousands of
  other griddap datasets for
  [`accessERDDAP()`](https://camilleross.org/datamatch/reference/accessERDDAP.md).

- **HYCOM now reaches 2024, and FVCOM 2025.** Both had stopped short,
  HYCOM at 2015 and FVCOM at 2013. Each shipped a single archive.
  Neither stopping point was a limit of the data.

  [`hycom_archives()`](https://camilleross.org/datamatch/reference/hycom_archives.md)
  now carries the 1994–2015 reanalysis plus the seven operational
  experiments that follow it, to September 2024. `hycom_covering(date)`
  says which span a given day. They overlap. Where two cover a date the
  choice between them is a judgement. The reanalysis is more internally
  consistent, the operational run more recent, and nothing picks for
  you. One archive is read per call. A request falling outside the one
  named is told which others hold it rather than being stitched to them
  silently.

  The seam that matters is the run rather than the grid. `GLBv0.08` and
  `GLBy0.08` hold the same 126 latitudes between 40 and 45 °N
  identically. On a mid-latitude shelf the cells line up across it.
  `GLBy0.08` stores longitude 0–360 where `GLBv0.08` stores −180…180.
  The convention is read off the coordinates rather than recorded. A box
  given negative west works against either.

  [`fvcom_archives()`](https://camilleross.org/datamatch/reference/fvcom_archives.md)
  gains `GOM7`, the archived operational forecast, hourly on a
  207,081-node mesh from 2025. It is deliberately **not** presented as a
  continuation of the `GOM3` hindcast. The mesh, the step and whether
  the output is retrospective all change at once. `GOM7` saves no wind
  stress. Between 2014 and 2024 NECOFS publishes neither archive, which
  is a gap in the source.

  [`accessFVCOM()`](https://camilleross.org/datamatch/reference/accessFVCOM.md)
  gains `frequency` and `hour` for sub-daily archives. It defaults to
  one snapshot a day. A month of hourly `GOM7` is 720 reads of a
  207,081-node field. A snapshot is an instant rather than a daily mean.
  [`upscale_time()`](https://camilleross.org/datamatch/reference/upscale_time.md)
  makes a real one.

- **CCMP winds, through
  [`accessCCMP()`](https://camilleross.org/datamatch/reference/accessCCMP.md).**
  The Cross-Calibrated Multi-Platform ocean surface wind analysis from
  Remote Sensing Systems: `WSPD`, `UWND`, `VWND` and `NOBS`, six-hourly
  from January 1993 to within days of the present. No account is needed.
  The registration RSS asks for covers their FTP service. The HTTPS
  archive is open.

  It is the longest and finest-in-time wind record the package can
  reach. The Copernicus L4 wind is monthly from mid-1994 or hourly only
  from 2007, with nothing daily between. CCMP is six-hourly throughout.

  Two costs. **It carries no wind stress.** The Copernicus product does,
  and stress cannot be recovered from these winds without choosing a
  drag coefficient. Where stress is the covariate, use Copernicus. And
  **there is no server-side subsetting**. RSS publishes static files. A
  day is one 33 MB global file however small the bounding box. A year is
  roughly 12 GB of transfer. Subsets are cached. A request for more than
  30 days says what it is about to download first.

  CCMP is stored on a **0–360 longitude grid**, alone among the sources
  here. `bounding_box` is given negative west as everywhere else and
  converted on the way in. The returned coordinates are negative west
  too. A CCMP result overlays the others without adjustment.

- **HYCOM, through
  [`accessHYCOM()`](https://camilleross.org/datamatch/reference/accessHYCOM.md).**
  Reads the HYCOM + NCODA GOFS 3.1 reanalysis (`GLBv0.08` `expt_53.X`,
  1994–2015) from the Naval Research Laboratory’s THREDDS server, in the
  same `sf` shape as everything else.

  It is worth having for two things GLORYS cannot give. HYCOM publishes
  `salinity_bottom` and `water_temp_bottom` as **fields**. `BOTS` is an
  ordinary request rather than a derivation from the full depth column.
  HYCOM is also an **independent model**. Agreement with Copernicus is
  evidence in a way either alone is not.

  HYCOM publishes instantaneous fields every three hours and no mean at
  all. None is invented. `frequency = "daily"` takes one **snapshot**
  per day at `hour`. `frequency = "3hourly"` returns every step with an
  `HOUR` column. A real mean is
  [`upscale_time()`](https://camilleross.org/datamatch/reference/upscale_time.md)’s
  job. The archive also has gaps, with some steps simply absent. A daily
  request at a missing hour skips that day and says so.

- **Any FVCOM endpoint, through
  [`fvcom_archive()`](https://camilleross.org/datamatch/reference/fvcom_archive.md).**
  FVCOM is a model rather than a data product. There is no global
  archive of it. Groups run it for their own coastlines and publish on
  their own servers.
  [`fvcom_archives()`](https://camilleross.org/datamatch/reference/fvcom_archives.md)
  ships only what one server publishes for the Northeast US.

  `fvcom_archive(url)` describes any other FVCOM endpoint. It opens it
  once to read the mesh size, period, and which fields that run actually
  saved. The result is passed to `accessFVCOM(archive = )`. This works
  because the reader depends on FVCOM’s structure rather than on the
  region. A URL that is wrong, blocked, or not FVCOM fails there with
  the reason instead of part-way through a fetch.

- **FVCOM, through
  [`accessFVCOM()`](https://camilleross.org/datamatch/reference/accessFVCOM.md).**
  Reads NECOFS, the Northeast Coastal Ocean Forecast System, from the
  UMass Dartmouth THREDDS server over OPeNDAP. It returns the same `sf`
  shape
  [`accessEnvDat()`](https://camilleross.org/datamatch/reference/accessEnvDat.md)
  does.
  [`matchData()`](https://camilleross.org/datamatch/reference/matchData.md)
  and everything downstream work unchanged.
  [`fvcom_variables()`](https://camilleross.org/datamatch/reference/fvcom_variables.md)
  and
  [`fvcom_archives()`](https://camilleross.org/datamatch/reference/fvcom_archives.md)
  say what can be read. Currently that is the 30-year GOM3 hindcast,
  1978–2013, monthly means.

  Variables reuse the Copernicus names for the same quantities. A
  covariate lands in a column of the same name from either source.
  **They are not interchangeable.** One is a regional model on a
  triangular mesh, the other a global reanalysis. Which was used is
  worth recording.

  Two things behave unlike the Copernicus path, both because FVCOM is an
  unstructured mesh:

  - **Scalars are on mesh nodes and velocities on element centroids.**
    Those are two different sets of points, 48,451 and 90,415 on GOM3.
    Fetching both in one call is an error rather than a silent
    interpolation of one onto the other. That is the same spirit as
    refusing to mix two Copernicus grids. - **`BOTS` costs nothing.**
    FVCOM’s sigma coordinate makes the deepest layer the sea floor at
    every node. Bottom salinity is a layer index rather than the
    derivation it needs against GLORYS. A sigma layer is not a depth,
    though. The deepest sits at 98.9% of the local column.

  Only the monthly means are offered. The hourly hindcast carries
  342,348 time steps. `nc_open()` reads the whole time coordinate before
  returning. The request exceeds the server’s DAP timeout. The failure
  takes over ten minutes to arrive and says only `NetCDF: DAP failure`.
  Sub-monthly FVCOM would mean reading the per-file datasets behind the
  aggregation, a month at a time. Reading FVCOM needs `ncdf4`, a
  `Suggests`, and a route to a plain-HTTP service on port 8080.

- **Surface wind and stress.** Six new variables from the Copernicus L4
  wind product: `WSPD` (speed), `UWND`/`VWND` (components),
  `TAUX`/`TAUY` (stress components) and `TAU` (stress magnitude). Wind
  is its own product on its own 0.25° grid, running from June 1994. It
  is a separate
  [`accessEnvDat()`](https://camilleross.org/datamatch/reference/accessEnvDat.md)
  call from `SST` as usual.

  Stress rather than speed is what sets mixing and Ekman pumping. The
  two are not interchangeable. Stress is roughly quadratic in speed.
  Note also that the monthly `WSPD` is averaged as a *speed*. It exceeds
  the magnitude of the mean vector wherever direction varied within the
  month.

- **`frequency = "hourly"`.** Copernicus publishes its L4 wind hourly or
  monthly and nothing between. There is no daily wind to fetch. Hourly
  is the way to a sub-monthly wind field. `upscale_time(to = "day")`
  aggregates it. That keeps the choice of summary, mean or maximum, with
  the caller.

  Hourly results carry an `HOUR` column.
  [`matchData()`](https://camilleross.org/datamatch/reference/matchData.md)
  joins on it. Observations matched against hourly data need an hour of
  their own, on UTC. A day is one download at either step. Hourly costs
  no extra requests. It costs 24 times the rows.

  `frequency = "daily"` is refused for the wind variables, and
  `"hourly"` for everything else, both before anything is downloaded.
  `WSPD` and `TAU` are magnitudes the hourly product does not carry.
  They are monthly only.

- **`upscale_time(to = "day")`.** The time axis now goes hour, day,
  month, year rather than starting at day.

- **Bottom salinity, as `BOTS`.** GLORYS12V1 publishes potential
  temperature at the sea floor but no salinity counterpart. In
  reanalysis mode `BOTS` is *derived*. The full salinity column is
  fetched and the deepest wet level in each cell kept. The depth that
  value came from is returned as `BOTS_depth` rather than left to be
  assumed. The deepest wet model level is not the sea floor, and in deep
  water can sit well above it.

  `BOTS` needs the whole depth column. It must be fetched on its own.
  Mixing it with a surface variable is an error rather than a quiet
  second download. It is also much more expensive than a surface
  variable, downloading roughly fifty levels to keep one.
  [`accessEnvDat()`](https://camilleross.org/datamatch/reference/accessEnvDat.md)
  says so when it starts.

  In forecast mode none of this applies. The analysis-and-forecast
  product publishes `sob` outright. `BOTS` is an ordinary variable
  there, fetches alongside `BOTT`, and returns no `BOTS_depth`. The two
  are the same quantity but not the same number. A record spanning both
  modes has a seam in it.

- `variable_dictionary("wind")` filters the catalog to the wind
  variables. `variable_dataset(frequency = "hourly")` reports which have
  an hourly dataset.

### Bug fixes

- **[`upscale_time()`](https://camilleross.org/datamatch/reference/upscale_time.md)
  and
  [`downscale_time()`](https://camilleross.org/datamatch/reference/downscale_time.md)
  did not record the step they produced.** The result’s resolution was
  left to be inferred from its own time stamps. That fails when there
  are too few periods to tell. One day of hourly data aggregated to
  daily is a single day in a single month, indistinguishable by
  inspection from monthly data.
  [`detect_temporal_resolution()`](https://camilleross.org/datamatch/reference/detect_temporal_resolution.md)
  fell back to monthly.
  [`matchData()`](https://camilleross.org/datamatch/reference/matchData.md)
  would then join by month and quietly ignore the day. Both now record
  the target step, which they know exactly.

- **A `yearday` column could be matched on as though it were the year.**
  [`matchData()`](https://camilleross.org/datamatch/reference/matchData.md)
  finds a table’s time columns by prefix, and `yearday` begins with
  `year`. With no plain `year` column beside it to win the tiebreak, it
  was renamed to `YEAR` without complaint. Every row then went into a
  period no `source` covers. The join came back all `NA` behind a
  warning about uncovered periods. That reads like a gap in the data
  rather than a mistake.

  Day-of-year names are now never matched on, for any time column. Those
  are `yearday`, `dayofyear`, `jday`, `doy` and the usual variants. A
  table carrying one and no real year or day column gets the
  missing-column error instead.

- **The missing-column error now names the columns it passed over.** The
  lookup stays a prefix match. `obs_month` and `survey_year` are still
  not recognised. Rather than only saying what it looked for, the error
  lists the similar names that are present and asks for the intended one
  to be renamed. Suggesting is not selecting. Widening the rule to a
  contains match would have swept up `jday` and `yearday` alongside
  `obs_month`, trading a clear error for a wrong answer.

  [`matchData()`](https://camilleross.org/datamatch/reference/matchData.md)’s
  own documentation had claimed `obs_month` would be recognised. That
  was never true. It now describes the prefix rule the code implements.

### Documentation

- **The README is now a front door rather than a manual.** It had grown
  to 1,618 lines, much of it duplicating the four vignettes. The
  per-source deep dives, the full reference list and the error-message
  guide now live in
  [`vignette("sources")`](https://camilleross.org/datamatch/articles/sources.md).
  The README keeps orientation, installation, a quick start, and a short
  section per source, at 535 lines.

  The documentation guards move with the content. Every export is still
  named in the README. The citation guards now read the vignettes as
  well. A source is still required to be cited somewhere a reader will
  meet it.

- **The README is orientation now, and the depth is in vignettes.** It
  had grown to 11,600 words, a forty-five minute read, because every
  capability added a section to it. It is now 9,000. What left went into
  two new articles rather than being deleted:

  - **Working with what comes back** covers resampling between grids and
    time steps, filling satellite gaps, the four plots, and what
    `n_workers` actually buys. - **Static and basin-scale covariates**
    covers seafloor terrain and the climate indices, including what TPI
    measures and why the indices are not interchangeable.

  The deeper parts of “Satellite or model?”, “Bottom salinity” and
  “Downloads run in parallel” moved into the existing articles. Each
  leaves a short summary and a link behind. Four articles now: getting
  started, choosing a source, working with the result, and the other
  covariates.

- **A function reference table.** Every export, grouped by what it is
  for, in one place in the README. That is what the depth moving out
  required. The README says what each function is and where to read
  more, rather than explaining every one at length.

- The contents list was rebuilt to match, and every internal link
  checked. Two pointed at sections that had moved to a vignette.

## datamatch 0.1.0

### Bug fixes

- **Variables could be silently mislabelled in multi-variable
  downloads.** This can affect results already in hand. It is worth
  checking rather than just reading.

  [`accessEnvDat()`](https://camilleross.org/datamatch/reference/accessEnvDat.md)
  named result columns positionally from `vars`. Copernicus returns
  layers in the NetCDF’s own order, which is alphabetical by variable
  code. The two agreed only by coincidence. Requesting `c("SST", "SSS")`
  sends `c("thetao", "so")` and gets back `so` first. The columns were
  labelled the wrong way round:

      # before the fix, Gulf of Maine, January 2010
      SST = 32.69     # 32.69 PSU of salinity, in the temperature column
      SSS = 6.18      # 6.18 C of temperature, in the salinity column

  There was no warning. Any download of two or more variables whose
  requested order differed from the alphabetical order of their
  Copernicus codes was affected. Single-variable downloads never were.
  Neither were requests that happened to be in alphabetical code order.

  *Checking existing results:* look for a column whose values sit in the
  wrong range for its name, such as salinity near 32 in an `SST` column.
  Re-running the fetch fixes it. The cached NetCDF files were always
  correct. Only the naming was wrong.

  *The fix:*
  [`order_layers()`](https://camilleross.org/datamatch/reference/order_layers.md)
  strips the depth suffix that 3D variables carry
  (`thetao_depth=0.494025`) and selects layers by matching the variable
  code. Naming cannot drift from content.

- **`Expected N variable column(s)` blamed the depth range for every
  cause.** The check that caught the problem above could only count
  columns. It guessed:

      Error: Expected 4 variable column(s) but the download returned 2. This usually
      means the depth range spans several model levels...

  For a request whose real problem was two variables the dataset never
  returned, that pointed in the wrong direction. The two causes are now
  distinguished. A variable the download omitted is named along with
  what did arrive. A code appearing on several layers is reported as the
  depth-range problem it is, with the levels it returned.

- **Daily datasets whose identifier ends in `P1D` fetched one day per
  month.**
  [`accessEnvDat()`](https://camilleross.org/datamatch/reference/accessEnvDat.md)
  decided whether a dataset was daily by reading a single character
  three from the end of `dataset_id`. That is `D` in `..._P1D-m`, which
  the model products use. It is `P` in `..._P1D`, which the satellite
  ocean colour products use. An explicitly passed ocean colour daily
  dataset was treated as monthly. Only day 1 of each month was
  downloaded. The frequency token is now matched as such.

- **matchData() returned rows grouped by period, not in the order they
  went in.** Rows are processed a period at a time. A table whose
  periods were interleaved came back reordered. Anyone aligning the
  result against the input by position, through
  [`cbind()`](https://rdrr.io/r/base/cbind.html) or by assigning a
  column straight across, would have got silently mismatched rows. The
  order is now restored before returning.

- **Sparse daily data could be matched as though it were monthly.**
  [`detect_temporal_resolution()`](https://camilleross.org/datamatch/reference/detect_temporal_resolution.md)
  infers daily data from more than one day within a month. A set of
  survey dates, one per month, was indistinguishable from monthly data
  by inspection.
  [`matchData()`](https://camilleross.org/datamatch/reference/matchData.md)
  would join by month and ignore the day.

  [`accessEnvDat()`](https://camilleross.org/datamatch/reference/accessEnvDat.md)
  knows which dataset it fetched. It now records the step on the result.
  [`detect_temporal_resolution()`](https://camilleross.org/datamatch/reference/detect_temporal_resolution.md)
  trusts that over the heuristics. Passing `temporal_resolution`
  explicitly still overrides both.

- **Failed downloads surfaced as an unreadable file.** A run of failures
  warned and returned a status code the caller ignored. The error
  appeared later from
  [`terra::rast()`](https://rspatial.github.io/terra/reference/rast.html)
  on a file that was never written. Failures now raise where they
  happen, carrying the Copernicus client’s output.

### Breaking changes

- **[`matchData()`](https://camilleross.org/datamatch/reference/matchData.md)’s
  arguments are now `dat` and `source`**, replacing `speciesDat` and
  `envDat`.

  The function was never specific to species observations or
  environmental data. It is a spatiotemporal nearest-feature join
  between two `sf` point objects. It works as well for tag positions
  against a model field, moorings against satellite retrievals, or one
  gridded product against another. The old names described one use of it
  as though it were the only one.

  **The old names still work**, with a warning. Existing scripts and
  `taupatch` keep running. They will be removed in a later version.

  ``` r

  matchData(observations, env)                 # positional, unchanged
  matchData(dat = observations, source = env)  # new names
  matchData(speciesDat = obs, envDat = env)    # still works, warns
  ```

  One related change. A `source` column whose name collides with one
  already in `dat` is now suffixed **`.matched`** rather than `.env`,
  for the same reason.

- **The `BigelowLab/copernicus` dependency is gone.** It was used in two
  places, both in
  [`accessEnvDat()`](https://camilleross.org/datamatch/reference/accessEnvDat.md),
  and both are now internal. This removes the `Remotes:` field and the
  hand-created `~/.copernicusdata` file that a new machine previously
  needed.

  **The download cache has moved** to
  `tools::R_user_dir("datamatch", "cache")`. Files downloaded under the
  old scheme are not found there and would be re-downloaded. To keep
  using them:

  ``` r

  options(datamatch.cache = readLines("~/.copernicusdata"))   # in .Rprofile
  ```

  `getOption("datamatch.cache")` and the `DATAMATCH_CACHE` environment
  variable both override the default. The Copernicus client is located
  via `getOption("datamatch.copernicusmarine")` or the `PATH`. A missing
  client now says so, with install instructions.

### New features

- **Daily data.** `accessEnvDat(frequency = "daily")` fetches the daily
  datasets rather than the monthly means, expanding each requested month
  into its days.

  Daily is not simply the monthly identifier at a finer step. The
  catalog records what Copernicus actually publishes. `PH`, `PP`,
  `DIATO` and `DINO` are monthly composites only. Requesting them daily
  is refused before anything is downloaded. Daily `CHL` comes from the
  gap-free interpolated ocean colour dataset, whose cloud gaps
  Copernicus has already filled.
  [`fill_satellite_gaps()`](https://camilleross.org/datamatch/reference/fill_satellite_gaps.md)
  has nothing to do on it.
  [`accessEnvDat()`](https://camilleross.org/datamatch/reference/accessEnvDat.md)
  says so when it makes the substitution.

  [`variable_dataset()`](https://camilleross.org/datamatch/reference/variable_dataset.md)
  takes `frequency` too. It returns `NA` where no daily dataset exists.

  `dates` names the exact dates to fetch. That is the argument to use
  when matching daily data to observations:

  ``` r

  accessEnvDat(vars = "SST", dates = unique(observations$date), bounding_box = bb)
  ```

  Survey dates differ from month to month. A day-of-month rule does not
  describe them. `YYYYMMDD` strings, `YYYY-MM-DD` strings and `Date`
  objects are all accepted. Dates are sorted and deduplicated. A date
  the calendar does not have is an error naming it rather than a
  silently dropped request.

  `dates` replaces `years` and `months`. Those must not be given
  alongside it. `dates` implies `frequency = "daily"`. Passing it with
  an explicit `frequency = "monthly"` is a contradiction and an error.

  Since it fetches only the dates named, it is also how a long record is
  sampled rather than fetched whole.

  **Monthly remains the default.** A call naming neither `frequency` nor
  `days` fetches monthly means exactly as before.

- **Downloads run in parallel.** Only the days not already cached are
  fetched, and they go out `n_workers` at a time (default 4). A month of
  daily SST and SSS takes about 40 seconds rather than about 160.

  A failed day no longer abandons the rest. Every day is attempted.
  Successful ones stay in the cache. The error names each day that
  failed. Re-running the same call retries only those. Reading and
  converting the files stays in the calling session. Those are local
  reads. Returning each day’s data frame from a worker would cost more
  than the read saves.

- **Resampling.**
  [`upscale_grid()`](https://camilleross.org/datamatch/reference/upscale_grid.md),
  [`downscale_grid()`](https://camilleross.org/datamatch/reference/downscale_grid.md),
  [`upscale_time()`](https://camilleross.org/datamatch/reference/upscale_time.md)
  and
  [`downscale_time()`](https://camilleross.org/datamatch/reference/downscale_time.md)
  move data between grids and time steps, each with a choice of method.
  Targets may be a resolution or another object’s grid. Aggregation
  guards partial coverage with `min_coverage`. Interpolation defaults to
  the methods that do not invent structure.

- **Plotting.**
  [`plot_env()`](https://camilleross.org/datamatch/reference/plot_env.md),
  [`plot_coverage()`](https://camilleross.org/datamatch/reference/plot_coverage.md),
  [`plot_series()`](https://camilleross.org/datamatch/reference/plot_series.md)
  and
  [`plot_matched()`](https://camilleross.org/datamatch/reference/plot_matched.md),
  in base graphics, each returning the data it drew.

- **`TPI`** joins the bathymetry covariates. It is a cell’s depth
  relative to its neighbours. It separates banks from basins where plain
  depth cannot.

- **`LCR`**, the Labrador Current retroflection index, joins the climate
  index catalog. It was published with Jutras et al. (2023) and is cited
  in
  [`index_dictionary()`](https://camilleross.org/datamatch/reference/index_dictionary.md).

- **Every climate index now declares its `units`**, surfaced in
  [`index_dictionary()`](https://camilleross.org/datamatch/reference/index_dictionary.md).
  Most are standardized anomalies, in standard deviations rather than
  anything physical. Only `AMO` (degrees C) and `AMOC` (Sverdrups) carry
  real units. A coefficient fitted to one of those is not comparable
  with one fitted to `NAO`. A table of model output gave no way to tell.

- **`AMOC`**, the overturning transport measured by the RAPID array at
  26.5°N, joins it too. Unlike the other indices this is a direct
  measurement rather than a pressure or SST pattern. That is also its
  limitation. It begins in April 2004 and is recorded far south of the
  shelf. It describes the basin-scale circulation the Labrador and slope
  currents sit within rather than local conditions.

  RAPID publishes only NetCDF at a stable URL. This one is downloaded as
  bytes and read with `ncdf4` (a `Suggests`) rather than parsed as text.
  The twelve-hourly series is averaged to monthly. The file is cached
  like the Copernicus downloads. It is over a megabyte. RAPID times out
  on repeated requests. The time origin is read from the file rather
  than hard-coded, as RAPID has re-based it across releases.

- **Cached indices now expire on their provider’s publishing cadence.**
  A living dataset does not quietly stop being current. Each index
  records how its source updates. That is monthly for the NOAA indices,
  roughly yearly for `AMOC`, and never for `LCR`, which was published
  with a paper and ends at 2014. That cadence sets how long a cached
  copy is reused: a week, a month, or forever. Living indices
  re-download on their own. Finished ones are not re-fetched
  pointlessly.

  Staleness is judged from the data rather than the cache. A fresh
  download of a file the provider stopped updating is still stale. A
  series ending further behind the present than its source’s usual lag
  is reported, with the command to force a refresh.

  A failed download with a usable cached copy on disk returns that copy
  and warns, rather than erroring. A provider being briefly unreachable
  should not become an outage here. The warning is what stops the old
  copy being mistaken for a current one.

  [`climate_index_status()`](https://camilleross.org/datamatch/reference/climate_index_status.md)
  reports what is cached and what is due without downloading anything.
  It is safe offline.
  [`refresh_climate_index()`](https://camilleross.org/datamatch/reference/refresh_climate_index.md)
  forces a re-fetch and skips the indices that cannot change.

  The text indices were previously re-downloaded on every call and are
  now cached too. Downloading moved out of the NetCDF reader into a step
  every format shares.

- **A monthly workflow** checks the variable catalog against the live
  Copernicus catalogue and opens an issue when dataset identifiers
  drift.
