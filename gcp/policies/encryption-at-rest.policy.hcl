# P3 - Encryption at rest
#
# Google Cloud encrypts storage, disks and Cloud SQL with Google-managed keys
# by default, so this policy enforces the stronger setting: customer-managed
# encryption keys (CMEK) from Cloud KMS.
#
# Enforced as mandatory_overridable: an authorised user can override a failed
# run in HCP Terraform.

input "encryption_enforcement_level" {
  type    = string
  default = "mandatory_overridable"
}

resource_policy "google_storage_bucket" "customer_managed_key" {
  enforcement_level = input.encryption_enforcement_level

  enforce {
    condition     = core::try(attrs.encryption[0].default_kms_key_name, "") != ""
    error_message = "Storage bucket '${core::try(attrs.name, "unknown")}' must be encrypted with a customer-managed key. Set encryption.default_kms_key_name. Fix it, or ask an authorised approver to override this run."
  }
}

resource_policy "google_compute_disk" "customer_managed_key" {
  enforcement_level = input.encryption_enforcement_level

  enforce {
    condition     = core::try(attrs.disk_encryption_key[0].kms_key_self_link, "") != ""
    error_message = "Compute disk '${core::try(attrs.name, "unknown")}' must be encrypted with a customer-managed key. Set disk_encryption_key.kms_key_self_link."
  }
}

resource_policy "google_sql_database_instance" "customer_managed_key" {
  enforcement_level = input.encryption_enforcement_level

  enforce {
    condition     = core::try(attrs.encryption_key_name, "") != ""
    error_message = "Cloud SQL instance '${core::try(attrs.name, "unknown")}' must be encrypted with a customer-managed key. Set encryption_key_name."
  }
}
