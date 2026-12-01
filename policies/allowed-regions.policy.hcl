# P1 - Allowed regions only
#
# Every Azure resource with a location must be deployed to an approved region.
# A resource can be exempted for a limited time (P4) by tagging it with
# policy_exception = "<ID>", where <ID> is a live entry in exceptions.json
# that lists "allowed-regions".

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

    # P4: honour a live exception that covers this policy
    exception_id    = core::try(attrs.tags.policy_exception, "")
    exception       = core::try(local.exception_register[local.exception_id], null)
    exception_valid = core::try(
      core::contains(local.exception.policies, "allowed-regions") && core::timecmp(core::timestamp(), local.exception.expires) < 0,
      false
    )
    exception_note = local.exception_id == "" ? "" : (
      local.exception == null ? " Exception ${local.exception_id} is not in the register." : " Exception ${local.exception_id} expired on ${core::try(local.exception.expires, "unknown")} or does not cover allowed-regions."
    )
  }

  enforcement_level = "mandatory"

  enforce {
    condition     = core::contains(input.allowed_regions, local.location) || local.exception_valid
    error_message = "${local.kind} '${local.name}' is in '${local.location}'. Approved regions are: ${core::join(", ", input.allowed_regions)}.${local.exception_note}"
  }
}
