# P1 - Allowed regions only
#
# Every regional AWS resource must be deployed to an approved region. From AWS
# provider v6 each regional resource has a "region" attribute that defaults to
# the provider's region, so this checks every resource, not just the provider.

input "allowed_regions" {
  type        = list(string)
  default     = ["eu-west-2", "eu-west-1"]
  description = "AWS regions resources may be deployed to."
}

resource_policy "aws_*" "allowed_regions" {
  filter = core::try(attrs.region, null) != null

  locals {
    kind   = core::try(meta.type, "Resource")
    name   = core::try(attrs.tags["Name"], attrs.name, attrs.bucket, attrs.identifier, "unnamed")
    region = core::lower(core::trimspace(core::try(attrs.region, "")))
  }

  enforcement_level = "mandatory"

  enforce {
    condition     = core::contains(input.allowed_regions, local.region)
    error_message = "${local.kind} '${local.name}' is in '${local.region}'. Approved regions are: ${core::join(", ", input.allowed_regions)}."
  }
}
