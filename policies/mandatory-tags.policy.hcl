# T3 - Mandatory tags
#
# Every Azure resource that supports tags must carry owner, cost_centre and
# environment, and environment must be one of the allowed values.

input "required_tags" {
  type        = list(string)
  default     = ["owner", "cost_centre", "environment"]
  description = "Tags every taggable resource must have."
}

input "allowed_environments" {
  type        = list(string)
  default     = ["dev", "test", "prod"]
  description = "Allowed values for the environment tag."
}

locals {
  # azurerm resources whose "tags" attribute is a list, not key/value tags
  tags_not_a_map = [
    "azurerm_api_management_named_value",
    "azurerm_api_management_workspace_named_value",
    "azurerm_sentinel_threat_intelligence_indicator",
  ]
}

resource_policy "azurerm_*" "mandatory_tags" {
  # Only resources whose schema has a map-typed tags attribute
  filter = !core::contains(local.tags_not_a_map, core::try(meta.type, "")) && core::try(attrs.tags, "unsupported") != "unsupported"

  locals {
    kind        = core::try(meta.type, "Resource")
    name        = core::try(attrs.name, "unnamed")
    tags        = core::try(attrs.tags, null)
    missing     = [for t in input.required_tags : t if core::trimspace(core::try(local.tags[t], "")) == ""]
    environment = core::lower(core::try(local.tags["environment"], ""))
  }

  enforcement_level = "mandatory"

  enforce {
    condition     = core::length(local.missing) == 0
    error_message = "${local.kind} '${local.name}' is missing required tags: ${core::join(", ", local.missing)}. Add them to the resource (required: ${core::join(", ", input.required_tags)})."
  }

  enforce {
    condition     = local.environment == "" || core::contains(input.allowed_environments, local.environment)
    error_message = "${local.kind} '${local.name}' has environment = '${local.environment}'. Allowed values are: ${core::join(", ", input.allowed_environments)}."
  }
}
