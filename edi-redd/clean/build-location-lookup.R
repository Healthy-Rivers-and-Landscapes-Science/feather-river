# Combined location lookup: one row per EDI (published) location, with the
# drone and ground survey names that map to it.
# Built from the two crosswalks (data/crosswalk/) and the published site list
# (data/edi.1802.4/survey_site_area.csv) and the cleaned 2024-2025 data.
# Edit the crosswalk CSVs (not the output) to change a match, then re-run.
library(tidyverse)
library(here)

xw_dir <- here("edi-redd", "data", "crosswalk")
drone_xw  <- read_csv(file.path(xw_dir, "drone_to_edi_location_crosswalk.csv"), show_col_types = FALSE)
ground_xw <- read_csv(file.path(xw_dir, "ground_to_edi_location_crosswalk.csv"), show_col_types = FALSE)
published <- read_csv(here("edi-redd", "data", "edi.1802.4", "survey_site_area.csv"), show_col_types = FALSE) |>
  distinct(edi_location = location)

drone_clean  <- read_csv(here("edi-redd", "data", "clean", "drone_redd_clean.csv"), show_col_types = FALSE)
ground_clean <- read_csv(here("edi-redd", "data", "clean", "ground_redd_clean.csv"), show_col_types = FALSE)
schedule     <- read_csv(here("edi-redd", "data", "clean", "flight_schedule_clean.csv"), show_col_types = FALSE)

# collapse the many-names-per-site case into one row per EDI site
collapse_xw <- function(xw, name_col, prefix) {
  xw |>
    group_by(edi_location) |>
    summarise(
      "{prefix}_location" := paste(.data[[name_col]], collapse = "; "),
      "{prefix}_basis"    := paste(unique(basis), collapse = "; "),
      "{prefix}_note"     := paste(na.omit(note[note != ""]), collapse = " | "),
      .groups = "drop"
    )
}

# rows per EDI site in the 2024-2025 data (keyed by the EDI name already applied)
n_drone  <- drone_clean  |> count(edi_location, name = "n_drone_rows_2024_2025")
n_ground <- ground_clean |> count(edi_location, name = "n_ground_rows_2024_2025")

location_lookup <- published |>
  full_join(collapse_xw(drone_xw,  "drone_location",  "drone"),  by = "edi_location") |>
  full_join(collapse_xw(ground_xw, "ground_location", "ground"), by = "edi_location") |>
  left_join(n_drone,  by = "edi_location") |>
  left_join(n_ground, by = "edi_location") |>
  mutate(
    in_published_edi = edi_location %in% published$edi_location,
    n_drone_rows_2024_2025  = replace_na(n_drone_rows_2024_2025, 0L),
    n_ground_rows_2024_2025 = replace_na(n_ground_rows_2024_2025, 0L)
  ) |>
  relocate(in_published_edi, .after = edi_location) |>
  arrange(desc(in_published_edi), edi_location)

write_csv(location_lookup, file.path(xw_dir, "location_lookup.csv"), na = "")

# gaps worth a look
message("EDI sites in the crosswalks that are NOT in the published site list:")
print(filter(location_lookup, !in_published_edi) |> select(edi_location, drone_location, ground_location))
message("Published sites with no drone or ground name in 2024-2025:")
print(filter(location_lookup, in_published_edi, is.na(drone_location), is.na(ground_location)) |> pull(edi_location))
# names in the cleaned data that have no crosswalk row
print(setdiff(unique(drone_clean$location),  drone_xw$drone_location))
print(setdiff(unique(ground_clean$location), ground_xw$ground_location))
print(setdiff(unique(schedule$location),     drone_xw$drone_location))
