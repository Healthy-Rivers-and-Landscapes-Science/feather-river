# edi-seine: Feather River Beach Seine Data Package

Code, metadata and cleaned data for the **Feather River Beach Seine Fish Survey Data, 1997-2025** package, prepared for publication on the [Environmental Data Initiative (EDI)](https://edirepository.org/) in support of the [Healthy Rivers and Landscapes Program](https://resources.ca.gov/Initiatives/Voluntary-Agreements-Page).

The data come from beach seine surveys run by the California Department of Water Resources (DWR) on the lower Feather River, from the Fish Barrier Dam (river mile 67) down toward the Sacramento River confluence. Each row of the published table is one species/length record from a seine haul, with the sample's location, river mile, gear, haul dimensions, water temperature and habitat descriptors repeated on every row of that sample.

**Status:** draft. The metadata is under review by the data owners (Kassie Henley and Ryon Kurth, DWR), and the package is not yet published. The EDI package number is still the placeholder `edi.000.1`. The plan is to update the package annually as new survey years are added.

## Data at a glance

| | |
|---|---|
| Output | `data/clean/all_seine_clean.csv` (about 60,700 rows) |
| Date range | 1997-01-21 to 2025-07-18 |
| Sampled years | 1997-2001, 2008-2009, 2013-2014, 2015-2025 (no data for 2002-2007 or 2010-2012) |
| Sites | 42 river-mile sites (225 recorded location names), river miles 12.5 to 66.5 |
| Channels | `LFC` (river mile 59 and up), `HFC` (27 to 59), `HFC DS LYR` (below 27, the HFC downstream of the lower Yuba River) |

Column definitions live in `publish/metadata/attributes/attributes_all_seine_clean.csv`; the methods write-up is in `publish/metadata/methods.docx`.

### Source data (`data/raw/`)

Three source periods are harmonized into one table:

| Period | Source file | Notes |
|---|---|---|
| 1997-2001 | `JPE_SR_all_seine_individuals1997-2001.xlsx` | One row per individual fish; temperatures in degrees F |
| 2008-2014 | `all_fields_seine_2008-2014.xlsx` | Records carry a `count`; UTM coordinates in source; haul `length`, `width` and `distance_out` are not published (inconsistent, unverified methods) |
| 2015-2025 | `FR Seining_2015_ 2025.accdb` | Access database; the database's "distance out" is treated as haul width |

Supporting files: `Site.xlsx` (river-mile sites), `Subsite Table.xlsx` (maps granular location names to river-mile sites), `River Miles.kmz` (river-mile markers, used for the crosswalk map) and `background/` (field datasheets and location lookup).

## Folder contents

```
edi-seine/
├── ingest/
│   └── read-data.R             # reads all raw sources into R objects
├── clean/
│   └── clean-data.R            # cleans and combines -> data/clean/all_seine_clean.csv
├── qc/
│   ├── qc-data.R               # QC flags, diagnostics and figures
│   └── rivermile-crosswalk-map.R  # one-off leaflet map for checking river-mile assignments
├── data/
│   ├── raw/                    # source files (see above)
│   └── clean/
│       ├── all_seine_clean.csv # the dataset to be published
│       └── diagnostics/        # crosswalks, removed rows, QC output and figures
├── publish/
│   ├── make-eml.R              # builds the EML from the data + metadata
│   ├── publish-data.R          # uploads/updates the package on EDI (still a stub)
│   ├── metadata/               # abstract, keywords, personnel, methods, attributes, etc.
│   └── eml/                    # generated EML output
├── scripts/setup.R             # restores the renv environment
├── renv.lock, renv/            # pinned R package versions
└── DESCRIPTION, NAMESPACE      # template boilerplate
```

### Scripts, in run order

1. **`ingest/read-data.R`** reads the two spreadsheets and the Access tables (via `mdb-tables`/`mdb-export`, so [mdb-tools](https://github.com/mdbtools/mdbtools) must be installed), plus the river-mile lookups. It is sourced by the cleaning script.
2. **`clean/clean-data.R`** does the cleaning and writes `all_seine_clean.csv`. Main steps:
   - decodes species, life stage, substrate, cover, stream feature, condition and weather using the source lookup tables
   - standardizes species names (spelling fixes and abbreviation codes confirmed with the data owner)
   - removes non-seine gear (`NETS`, `EF_SE`, `EF-SE`), the placeholder species `b` and rows with no date
   - converts 1997-2001 temperatures from F to C, treating 0 as not recorded
   - sets zero fork lengths (plus counts) to missing
   - sets `count` to 1 for 1997-2001 individual-fish records, and 2008-2014 `length`, `width` and `distance_out` to missing
   - applies documented single-record corrections to dates, water temperature and depth (each keyed on `sample_id` and explained in the script)
   - parses `n_hauls` from free-text comments
   - collapses substrate and cover to single comma-separated fields
   - assigns each location a river mile through a three-tier crosswalk (exact river-mile site, exact Subsite Table match, normalized Subsite Table match) followed by a hand-built manual crosswalk
   - derives `channel` (LFC, HFC, HFC DS LYR) from river mile
   - makes `sample_id` unique across sources by prefixing the source period (for example `2015-2025_1500`)
   - drops fields not published (coordinates, flow, weather, crew, comments and others)
3. **`qc/qc-data.R`** reads the clean CSV, flags suspicious values (depth, temperature, lengths, counts, dates, missing river mile and others), and writes `diagnostics/qc_flagged_rows.csv` and figures to `diagnostics/figures/`. Flagged rows are for review, not automatically removed.
4. **`publish/make-eml.R`** generates the EML from `data/clean/` and `publish/metadata/`. It contains a local copy of `hrlpub::make_eml_edi()` adjusted to this repo's `edi-seine/` subfolder layout. It only writes a local file and does not contact EDI.
5. **`publish/publish-data.R`** will use `hrlpub::publish_data_edi()` to upload to EDI. It is still the template stub and needs the EML path, publish type and reserved package number.

### Diagnostics (`data/clean/diagnostics/`)

| File | What it is |
|---|---|
| `location_river_mile_crosswalk.csv` | Every recorded location name and the river-mile site it was matched to, with the match method and row counts |
| `river_mile_unresolved.csv` | Locations the automatic Subsite Table matching could not resolve (resolved by the manual crosswalk in `clean-data.R`) |
| `non_seine_gear_types.csv` | Rows removed because the gear was not a beach seine |
| `seine_sample_shape.csv` | The `sample_shape` values dropped from the published table |
| `qc_flagged_rows.csv` | Rows flagged by `qc-data.R` |
| `rivermile_crosswalk_map.html` | Interactive map from `rivermile-crosswalk-map.R` |
| `figures/` | QC plots of the continuous variables |

### Metadata (`publish/metadata/`)

| File | Purpose |
|---|---|
| `abstract.txt`, `keywords.txt` (and `keywords/`), `intellectual_rights.txt`, `geographic_coverage.txt` | Standard EML text elements |
| `methods.docx` | Methods used in the EML |
| `personnel/personnel.csv` | Source of `personnel.txt` (creators and contact) |
| `attributes/attributes_all_seine_clean.csv` | Column definitions; `make-eml.R` writes the `.txt` EMLassemblyline reads |
| `taxonomic_coverage.txt` | Species list with ITIS authority IDs (tab-delimited, five columns) |
| `custom_units.txt` | Custom unit definitions |
| `*_for_review.*` | Copies of the methods and attributes sent to the data owners for review |

`personnel.txt` and the attributes `.txt` are generated from their CSVs, so edit the CSVs.

## Running the pipeline

All paths use `here::here("edi-seine", ...)`, so run scripts with the **repository root** (`feather-river/`) as the working directory or project.

```r
source("edi-seine/scripts/setup.R")    # once: restores the renv environment
source("edi-seine/clean/clean-data.R") # ingests raw data, cleans, writes the clean CSV (takes a few minutes)
source("edi-seine/qc/qc-data.R")       # QC flags and figures
source("edi-seine/publish/make-eml.R") # builds publish/eml/<package id>.xml
```

Inspect the generated EML and run `EMLassemblyline::issues()` if `make_eml()` reports problems before publishing.

## Adding a new survey year

1. Add the new records to the 2015-2025 Access database (or add the new source file and extend `ingest/read-data.R` and `clean/clean-data.R`).
2. Re-run `clean-data.R` and `qc-data.R`; check `river_mile_unresolved.csv` for new location names and add them to the manual crosswalk in `clean-data.R`.
3. Update the abstract, methods, attributes and personnel as needed, regenerate the EML with an incremented version (`edi.XXXX.<n+1>`), then publish with `publish-data.R` using `publish_type = "update"`.

## Open items before publication

- **`sample_area`:** for 2015-2025 it is length x width x average depth, which is a volume, but the attribute unit is `squareMeter`. Decide whether to drop depth from the formula or change the unit.
- **Confirm with the data owners (Kassie Henley, Ryon Kurth):**
  - the inferred dates for samples 1502 and 1645 (`clean-data.R`)
  - the meaning of `n/p` in `survey_condition` (126 records) and `lifestage` (145 records)
  - whether the 70 samples in the 2015-2025 `SAMPLE TBL` that have no catch rows are zero-catch hauls; they are currently absent from the dataset because the pipeline starts from the catch table
- **Regenerate and check the EML:** re-run `make-eml.R` (it also rebuilds `personnel.txt` from `personnel.csv`), inspect the XML and run `EMLassemblyline::issues()`.
- **Publish:** reserve an EDI package number to replace `edi.000.1`, set the update frequency in `make-eml.R`, and finish `publish-data.R`.

## Related resources

- [hrlpub](https://flowwest.github.io/hrlpub/): R package used for logging and EDI publishing
- [edi-hrl-pub-example](https://github.com/lucy-dwr/edi-hrl-pub-example): worked example of this workflow
