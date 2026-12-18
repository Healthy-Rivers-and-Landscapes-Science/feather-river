# Feather River Chinook salmon redd survey data (EDI edi.1802)

Cleaning, QC, and publishing code for the Feather River Chinook salmon redd survey
data package, **Redd survey data of Chinook salmon in the Feather River**.

**Published package:** [edi.1802.5](https://portal.edirepository.org/nis/mapbrowse?scope=edi&identifier=1802&revision=5)

The package has been published by the California Department of Water Resources (DWR)
for the Healthy Rivers and Landscapes Program. This folder holds the work for revision
5, which adds the 2024-2025 drone (UAV) and ground redd surveys to the 2014-2023 ground
survey data published in edi.1802.4.

## What is published

All files are written to `data/publish/` by `clean/clean-data.R`.

| File | Contents |
|------|----------|
| `redd_observation_w_zeros.csv` | edi.1802.4 table plus the 2024-2025 ground redds |
| `survey_site_dates.csv` | edi.1802.4 table plus the 2024-2025 ground survey weeks |
| `survey_site_area.csv` | republished unchanged from edi.1802.4 |
| `drone_redd_observation.csv` | new: 2024-2025 drone redd points and zero-redd records |
| `ground_survey_locations.zip` | new: shapefile of the ground survey location polygons |

## Folder structure

| Folder | Purpose |
|--------|---------|
| `ingest/` | `read-data.R` reads the raw survey workbooks and flight route shapefiles |
| `clean/` | `clean-data.R` cleans the drone and ground data and writes the publish tables; `build-location-lookup.R` builds the location name lookup |
| `qc/` | `qc-data.R` (QC figures) and `visualize-drone-redd.R` (QC map) write to `data/clean/diagnostics/` |
| `publish/` | metadata, `make-eml.R`, and `publish-data.R` for the EDI upload (see `publish/README.md`) |
| `data/raw/` | 2024-2025 drone and ground survey workbooks, flight schedules, and flight route shapefiles |
| `data/clean/` | cleaned intermediate data |
| `data/crosswalk/` | hand-edited tables that match drone and ground location names to the published EDI location names; `location_lookup.csv` combines them |
| `data/edi.1802.4/` | copy of the previously published data tables |
| `data/publish/` | files that go into the package |
| `archive_of_edi_1802.4_and_earlier/` | earlier publications, their data, and their scripts |

## Workflow

Run from the repository root (the `.Rproj` sets the project root for `here::here()`).

1. `clean/clean-data.R` reads the raw data (sourcing `ingest/read-data.R`), matches
   location names to the published EDI names, and writes `data/clean/` and `data/publish/`.
2. `clean/build-location-lookup.R` rebuilds `data/crosswalk/location_lookup.csv` from the
   two crosswalk files. To change a name match, edit the crosswalk file and re-run, not the lookup.
3. `qc/qc-data.R` and `qc/visualize-drone-redd.R` produce the QC figures and map.
4. `publish/make-eml.R` builds the EML from `publish/metadata/` and `data/publish/`
   (needs the `EDI_USER_ID` environment variable).
5. `publish/publish-data.R` evaluates and uploads the package (staging first; needs
   `EDI_USER_ID` and `EDI_PASSWORD`).

## Things to know about the data

- Beginning in 2024, drone surveys are the primary method and ground surveys are
  supplemental. Some sites were surveyed both ways, on different days, so a redd may
  appear in both the ground and the drone table.
- Zero-redd records for the drone survey come from DWR's flight route schedule (not published).
- The 2024-2025 ground workbooks list only redds that were found, so `survey_site_dates`
  includes only ground survey weeks in which a redd was found at the site, and there are
  no 2024-2025 zero-redd rows for ground-only sites.
- Each 2024-2025 ground row is one redd (`number_redds = 1`).

