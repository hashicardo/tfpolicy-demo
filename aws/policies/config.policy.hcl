# Shared settings for every policy in this policy set.

policy {
  terraform_config {
    required_version = ">= 1.17"
  }

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0.0, < 7.0.0"
    }
  }
}
