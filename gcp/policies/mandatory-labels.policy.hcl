# P2 - Mandatory labels
#
# Google Cloud calls tags "labels". Every resource that supports labels must
# carry owner, cost_centre and environment, and environment must be one of the
# allowed values. Labels set through the provider's default_labels count,
# because terraform_labels is checked first.

input "required_labels" {
  type        = list(string)
  default     = ["owner", "cost_centre", "environment"]
  description = "Labels every labelable resource must have."
}

input "allowed_environments" {
  type        = list(string)
  default     = ["dev", "test", "prod"]
  description = "Allowed values for the environment label."
}

resource_policy "google_*" "mandatory_labels" {
  # Only resources whose schema has a labels attribute
  filter = core::try(attrs.labels, "unsupported") != "unsupported"

  locals {
    kind        = core::try(meta.type, "Resource")
    name        = core::try(attrs.name, "unnamed")
    labels      = core::try(attrs.terraform_labels, attrs.labels, null)
    missing     = [for l in input.required_labels : l if core::trimspace(core::try(local.labels[l], "")) == ""]
    environment = core::lower(core::try(local.labels["environment"], ""))
  }

  enforcement_level = "mandatory"

  enforce {
    condition     = core::length(local.missing) == 0
    error_message = "${local.kind} '${local.name}' is missing required labels: ${core::join(", ", local.missing)}. Add them to the resource or the provider's default_labels (required: ${core::join(", ", input.required_labels)})."
  }

  enforce {
    condition     = local.environment == "" || core::contains(input.allowed_environments, local.environment)
    error_message = "${local.kind} '${local.name}' has environment = '${local.environment}'. Allowed values are: ${core::join(", ", input.allowed_environments)}."
  }
}
