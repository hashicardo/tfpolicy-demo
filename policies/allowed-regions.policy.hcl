# P1 - Allowed regions only
#
# Every Azure resource with a location must be deployed to an approved region.

input "allowed_regions" {
  type        = list(string)
  default     = ["uksouth", "ukwest"]
  description = "Azure regions resources may be deployed to."
}

resource_policy "azurerm_*" "allowed_regions" {
  filter = core::try(attrs.location, null) != null

  locals {
    kind     = core::try(meta.type, "Resource")
    name     = core::try(attrs.name, "unnamed")
    location = core::lower(core::join("", core::split(" ", core::try(attrs.location, ""))))
  }

  enforcement_level = "mandatory"

  enforce {
    condition     = core::contains(input.allowed_regions, local.location)
    error_message = "${local.kind} '${local.name}' is in '${local.location}'. Approved regions are: ${core::join(", ", input.allowed_regions)}."
  }
}
