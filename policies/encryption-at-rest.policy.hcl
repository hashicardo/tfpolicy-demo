# P3 - Encryption at rest
#
# Azure encrypts storage, disks and SQL with platform keys by default, so this
# policy enforces the stronger settings: infrastructure (double) encryption on
# storage accounts, customer-managed keys on managed disks, and TDE never
# switched off on SQL databases.
#
# Enforced as mandatory_overridable: an authorised user can override a failed
# run in HCP Terraform. For longer-lived cases, use a time-limited exception
# (P4) that lists "encryption-at-rest".

input "encryption_enforcement_level" {
  type    = string
  default = "mandatory_overridable"
}

resource_policy "azurerm_storage_account" "infrastructure_encryption" {
  locals {
    exception_id    = core::try(attrs.tags.policy_exception, "")
    exception_valid = core::try(
      core::contains(local.exception_register[local.exception_id].policies, "encryption-at-rest") && core::timecmp(core::timestamp(), local.exception_register[local.exception_id].expires) < 0,
      false
    )
  }

  enforcement_level = input.encryption_enforcement_level

  enforce {
    condition     = core::try(attrs.infrastructure_encryption_enabled, false) == true || local.exception_valid
    error_message = "Storage account '${core::try(attrs.name, "unknown")}' must set infrastructure_encryption_enabled = true (double encryption at rest). Fix it, or ask an authorised approver to override this run."
  }
}

resource_policy "azurerm_managed_disk" "customer_managed_key" {
  locals {
    exception_id    = core::try(attrs.tags.policy_exception, "")
    exception_valid = core::try(
      core::contains(local.exception_register[local.exception_id].policies, "encryption-at-rest") && core::timecmp(core::timestamp(), local.exception_register[local.exception_id].expires) < 0,
      false
    )
  }

  enforcement_level = input.encryption_enforcement_level

  enforce {
    condition     = core::try(attrs.disk_encryption_set_id, null) != null || local.exception_valid
    error_message = "Managed disk '${core::try(attrs.name, "unknown")}' must be encrypted with a customer-managed key. Set disk_encryption_set_id."
  }
}

resource_policy "azurerm_mssql_database" "tde_enabled" {
  enforcement_level = input.encryption_enforcement_level

  enforce {
    condition     = core::try(attrs.transparent_data_encryption_enabled, true) != false
    error_message = "SQL database '${core::try(attrs.name, "unknown")}' must keep transparent_data_encryption_enabled = true."
  }
}
