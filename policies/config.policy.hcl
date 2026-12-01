# Shared settings for every policy in this policy set.

policy {
  terraform_config {
    required_version = ">= 1.17"
  }

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.0.0, < 6.0.0"
    }
  }
}

# P4 exception register. In HCP Terraform this is set from exceptions.json as
# the "exceptions" policy set parameter, so exceptions are reviewed in Git.
input "exceptions" {
  type        = string
  default     = "{}"
  description = "Exception register as JSON: { \"<ID>\": { policies, expires, approved_by, ticket } }."
}

locals {
  exception_register = core::try(core::jsondecode(input.exceptions), {})
}
