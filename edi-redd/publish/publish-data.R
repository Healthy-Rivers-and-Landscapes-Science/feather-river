# Publish the data package to EDI (template: https://github.com/FlowWest/hrl-edi-template)
# Run make-eml.R first. edi.1802 already exists, so this is an update, not a new package.
#
# Needs the hrlpub package and your EDI credentials (see the hrl-docs
# "Publishing data to EDI" quickstart). Evaluate in staging before production.

library(hrlpub)
library(here)

edi_number <- "edi.1802.5"  # TODO: must match make-eml.R

publish_data_edi(publish_type = "update",
                 edi_number = edi_number,
                 publish_environment = "staging",  # TODO: "production" after the staging evaluation passes
                 # hrlpub's default looks in publish/eml at the project root
                 path_eml_file = here("edi-redd", "publish", "eml", paste0(edi_number, ".xml")))
