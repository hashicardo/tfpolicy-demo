# Shared settings for every policy in this policy set.

policy {
  terraform_config {
    required_version = ">= 1.17"
  }

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 6.0.0, < 8.0.0"
    }
  }
}
