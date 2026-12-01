terraform {
  required_version = ">= 1.17"

  required_providers {
    tfe = {
      source  = "hashicorp/tfe"
      version = "~> 0.84"
    }
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 3.0"
    }
    github = {
      source  = "integrations/github"
      version = "~> 6.0"
    }
    time = {
      source  = "hashicorp/time"
      version = "~> 0.12"
    }
  }
}

# Authenticates with TFE_TOKEN or `terraform login`.
provider "tfe" {
  organization = var.tfc_organization
}

# Authenticates with `az login`.
provider "azurerm" {
  features {}
  subscription_id = var.azure_subscription_id
}

provider "azuread" {}

# Authenticates with GITHUB_TOKEN, e.g. `export GITHUB_TOKEN=$(gh auth token)`.
provider "github" {
  owner = var.github_owner
}
