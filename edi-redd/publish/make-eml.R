# Make the EML for the next version of edi.1802 (EMLassemblyline workflow).
# Adapted from hrlpub::make_eml_edi() (template: https://github.com/FlowWest/hrl-edi-template).
#
# hrlpub::make_eml_edi() is not called directly because it
#   - looks for publish/metadata and data/clean at the project root (here()),
#     but this project keeps them under edi-redd/,
#   - reads a `date` column from every data table (survey_site_dates and
#     survey_site_area have none), and
#   - has no way to add the two shapefiles.
# The steps below are the same as that function's.
#
# Needs the EDI_USER_ID environment variable (your EDI user id, e.g. in .Renviron).

library(tidyverse)
library(here)
library(EMLassemblyline)

path_metadata <- here("edi-redd", "publish", "metadata")
path_data     <- here("edi-redd", "data", "publish")   # output of clean/clean-data.R
path_eml      <- here("edi-redd", "publish", "eml")

edi_number <- "edi.1802.5"  # TODO: confirm next revision (edi.1802.4 is the current one)
title <- "Redd survey data of Chinook salmon in the Feather River"
maintenance <- "Ongoing. Updated annually after each spawning season."

### Tables ----
# one data file + one attributes file (metadata/attributes/) per table
tables <- tribble(
  ~file,                          ~name,                          ~description,
  "redd_observation_w_zeros.csv", "Redd observations",            "Chinook salmon redd observations from ground surveys, 2014-2025, including surveyed locations with zero redds (2014-2023). Includes redd location, number of salmon on the redd, and redd depth, velocity, substrate, and size measurements where collected.",
  "survey_site_dates.csv",        "Survey site dates",            "Survey weeks in which each survey location was surveyed by ground survey, with the start and end date of each survey week.",
  "survey_site_area.csv",         "Survey site area",             "Survey location area, restoration status, and river mile.",
  "drone_redd_observation.csv",   "Drone redd observations",      "Chinook salmon redds marked on drone (UAV) orthomosaic imagery, 2024-2025, by location and date, including flight dates on which no redds were found."
)

### Shapefiles (published as zip files) ----
other_entities <- tribble(
  ~file,                          ~name,                          ~description,
  "drone_flight_routes.zip",      "Drone flight routes",          "Shapefile of the UAV flight route polygons used for the drone redd surveys (WGS 84). Field: mission, the flight route name.",
  "ground_survey_locations.zip",  "Ground survey locations",      "Shapefile of the ground redd survey location polygons (WGS 84). Field: location, the location name used in all of the tables."
)

# survey_site_area.csv is republished unchanged from edi.1802.4, so copy it into
# the publish folder (EMLassemblyline reads every data table from one folder)
file.copy(here("edi-redd", "data", "edi.1802.4", "survey_site_area.csv"),
          file.path(path_data, "survey_site_area.csv"), overwrite = TRUE)

missing_files <- setdiff(c(tables$file, other_entities$file), list.files(path_data))
if (length(missing_files) > 0) {
  stop("Not in ", path_data, " (clean/clean-data.R writes these): ",
       paste(missing_files, collapse = ", "), call. = FALSE)
}

### Temporal coverage ----
read_dates <- function(file, cols) {
  df <- read_csv(file.path(path_data, file), col_select = all_of(cols), show_col_types = FALSE)
  unlist(df, use.names = FALSE) |> as.Date()
}
all_dates <- c(
  read_dates("redd_observation_w_zeros.csv", "date"),
  read_dates("drone_redd_observation.csv", "date"),
  read_dates("survey_site_dates.csv", c("start_date", "end_date"))
)
temporal_coverage <- c(min(all_dates, na.rm = TRUE), max(all_dates, na.rm = TRUE)) |> as.character()

### Metadata text files EMLassemblyline reads ----
# attributes_<table>.csv (edited by hand) -> attributes_<table>.txt (tab separated)
walk(tables$file, function(file_name) {
  attributes_name <- paste0("attributes_", tools::file_path_sans_ext(file_name))
  # read everything as text and keep "NA" as the text "NA" (the missing value code)
  read_csv(file.path(path_metadata, "attributes", paste0(attributes_name, ".csv")),
           col_types = cols(.default = "c"), na = character()) |>
    write.table(file = file.path(path_metadata, paste0(attributes_name, ".txt")),
                sep = "\t", row.names = FALSE, quote = FALSE, na = "")
})
# personnel/personnel.csv (edited by hand) -> personnel.txt
read_csv(file.path(path_metadata, "personnel", "personnel.csv"), show_col_types = FALSE) |>
  write.table(file = file.path(path_metadata, "personnel.txt"),
              sep = "\t", row.names = FALSE, quote = FALSE, na = "")

### Make the EML ----
make_eml(
  path = path_metadata,
  data.path = path_data,
  eml.path = path_eml,
  dataset.title = title,
  temporal.coverage = temporal_coverage,
  maintenance.description = maintenance,
  data.table = tables$file,
  data.table.name = tables$name,
  data.table.description = tables$description,
  other.entity = other_entities$file,
  other.entity.name = other_entities$name,
  other.entity.description = other_entities$description,
  user.id = Sys.getenv("EDI_USER_ID"),
  user.domain = "EDI",
  package.id = edi_number
)

print("If issues are found, use EMLassemblyline::issues() for more information.")
