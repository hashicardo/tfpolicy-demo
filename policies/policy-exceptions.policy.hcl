# P4 - Time-limited exceptions
#
# Exceptions live in exceptions.json (reviewed by pull request) and reach
# HCP Terraform as the "exceptions" policy set parameter. A resource opts in
# with the tag policy_exception = "<ID>". The policies that accept exceptions
# (allowed-regions, encryption-at-rest) stop honouring an ID once it expires,
# with no clean-up needed.
#
# This advisory policy makes exceptions visible on every run: it warns about
# unknown IDs, expired IDs and IDs expiring in the next 14 days.

input "expiry_warning_window" {
  type        = string
  default     = "336h"
  description = "Warn when an exception expires within this duration (default 14 days)."
}

resource_policy "azurerm_*" "exception_register" {
  filter = core::try(attrs.tags.policy_exception, "") != ""

  locals {
    kind         = core::try(meta.type, "Resource")
    name         = core::try(attrs.name, "unnamed")
    exception_id = core::try(attrs.tags.policy_exception, "")
    exception    = core::try(local.exception_register[local.exception_id], null)
    expires      = core::try(local.exception.expires, "")
    not_expired  = core::try(core::timecmp(core::timestamp(), local.expires) < 0, false)
    not_expiring = core::try(core::timecmp(core::timeadd(core::timestamp(), input.expiry_warning_window), local.expires) < 0, false)
  }

  enforcement_level = "advisory"

  enforce {
    condition     = local.exception != null
    error_message = "${local.kind} '${local.name}' references exception ${local.exception_id}, which is not in the exception register."
  }

  enforce {
    condition     = local.exception == null || local.not_expired
    error_message = "Exception ${local.exception_id} on ${local.kind} '${local.name}' expired on ${local.expires}. The resource is now evaluated against the normal policies."
  }

  enforce {
    condition     = local.exception == null || !local.not_expired || local.not_expiring
    error_message = "Exception ${local.exception_id} on ${local.kind} '${local.name}' expires on ${local.expires}. Renew it through a pull request to exceptions.json or fix the resource."
  }
}
