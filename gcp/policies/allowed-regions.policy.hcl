# P1 - Allowed regions only
#
# Every regional or zonal Google Cloud resource must be deployed to an approved
# region. The region comes from "region", "location" or "zone" (with the zone
# suffix removed, so europe-west2-a counts as europe-west2). Global resources
# have none of these and are skipped.

input "allowed_regions" {
  type        = list(string)
  default     = ["europe-west2", "europe-west1"]
  description = "Google Cloud regions resources may be deployed to."
}

resource_policy "google_*" "allowed_regions" {
  filter = core::try(attrs.region, attrs.location, attrs.zone, null) != null

  locals {
    kind       = core::try(meta.type, "Resource")
    name       = core::try(attrs.name, "unnamed")
    zone_parts = core::split("-", core::try(attrs.zone, ""))
    zone_region = (
      core::length(local.zone_parts) > 2
      ? core::join("-", core::slice(local.zone_parts, 0, core::length(local.zone_parts) - 1))
      : ""
    )
    region = core::lower(core::try(attrs.region, attrs.location, local.zone_region))
  }

  enforcement_level = "mandatory"

  enforce {
    condition     = core::contains(input.allowed_regions, local.region)
    error_message = "${local.kind} '${local.name}' is in '${local.region}'. Approved regions are: ${core::join(", ", input.allowed_regions)}."
  }
}
