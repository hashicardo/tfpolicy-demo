terraform {
  required_version = ">= 1.17"

  required_providers {
    tfe = {
      source  = "hashicorp/tfe"
      version = "~> 0.84"
    }
  }
}

# Authenticates with TFE_TOKEN or `terraform login`.
provider "tfe" {
  organization = var.tfc_organization
}
