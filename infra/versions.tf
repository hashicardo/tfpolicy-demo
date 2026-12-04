terraform {
  required_version = ">= 1.17"

  # Organization and workspace come from TF_CLOUD_ORGANIZATION and TF_WORKSPACE
  cloud {}

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

# Credentials come from HCP Terraform dynamic provider credentials (OIDC),
# configured on the workspace by hcp-bootstrap. No secrets live here.
provider "azurerm" {
  features {}
  resource_provider_registrations = "none"
}
