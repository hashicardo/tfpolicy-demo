# P3 - Encryption at rest
#
# EBS volumes, RDS instances and EFS file systems can all be created
# unencrypted, and encryption can't be switched on afterwards without
# recreating them. This policy requires encryption on all three.
#
# Enforced as mandatory_overridable: an authorised user can override a failed
# run in HCP Terraform.

input "encryption_enforcement_level" {
  type    = string
  default = "mandatory_overridable"
}

resource_policy "aws_ebs_volume" "encrypted" {
  enforcement_level = input.encryption_enforcement_level

  enforce {
    condition     = core::try(attrs.encrypted, false) == true
    error_message = "EBS volume '${core::try(attrs.tags["Name"], "unnamed")}' must set encrypted = true. Fix it, or ask an authorised approver to override this run."
  }
}

resource_policy "aws_db_instance" "storage_encrypted" {
  enforcement_level = input.encryption_enforcement_level

  enforce {
    condition     = core::try(attrs.storage_encrypted, false) == true
    error_message = "RDS instance '${core::try(attrs.identifier, "unknown")}' must set storage_encrypted = true."
  }
}

resource_policy "aws_efs_file_system" "encrypted" {
  enforcement_level = input.encryption_enforcement_level

  enforce {
    condition     = core::try(attrs.encrypted, false) == true
    error_message = "EFS file system '${core::try(attrs.creation_token, "unknown")}' must set encrypted = true."
  }
}
