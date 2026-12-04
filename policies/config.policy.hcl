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
