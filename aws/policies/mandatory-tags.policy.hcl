# P2 - Mandatory tags
#
# Every AWS resource that supports tags must carry owner, cost_centre and
# environment, and environment must be one of the allowed values. Tags set
# through the provider's default_tags count, because tags_all is checked first.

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

resource_policy "aws_*" "mandatory_tags" {
  # Only resources whose schema has a tags attribute
  filter = core::try(attrs.tags, "unsupported") != "unsupported"

  locals {
    kind        = core::try(meta.type, "Resource")
    tags        = core::try(attrs.tags_all, attrs.tags, null)
    name        = core::try(local.tags["Name"], attrs.name, attrs.bucket, attrs.identifier, "unnamed")
    missing     = [for t in input.required_tags : t if core::trimspace(core::try(local.tags[t], "")) == ""]
    environment = core::lower(core::try(local.tags["environment"], ""))
  }

  enforcement_level = "mandatory"

  enforce {
    condition     = core::length(local.missing) == 0
    error_message = "${local.kind} '${local.name}' is missing required tags: ${core::join(", ", local.missing)}. Add them to the resource or the provider's default_tags (required: ${core::join(", ", input.required_tags)})."
  }

  enforce {
    condition     = local.environment == "" || core::contains(input.allowed_environments, local.environment)
    error_message = "${local.kind} '${local.name}' has environment = '${local.environment}'. Allowed values are: ${core::join(", ", input.allowed_environments)}."
  }
}
