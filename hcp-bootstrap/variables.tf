variable "tfc_organization" {
  description = "HCP Terraform organization."
  type        = string
}

variable "tfc_project" {
  description = "HCP Terraform project to create for the demo."
  type        = string
  default     = "shawbrook-tfpolicy-demo"
}

variable "workspace_name" {
  description = "API-driven workspace that the GitHub Actions pipeline runs against."
  type        = string
  default     = "tfpolicy-demo-azure"
}

variable "terraform_version" {
  description = "Terraform version for the workspace. Terraform policy needs 1.17 or later."
  type        = string
  default     = "1.17.2"
}

variable "github_owner" {
  description = "GitHub organization or user that owns the demo repository."
  type        = string
}

variable "github_repository" {
  description = "Name of the demo repository (it must already exist)."
  type        = string
  default     = "tfpolicy-demo"
}

variable "github_app_installation_name" {
  description = "Name of the HCP Terraform GitHub App installation with access to the repository."
  type        = string
}

variable "azure_subscription_id" {
  description = "Azure subscription for the demo resources."
  type        = string
}

variable "azure_location" {
  description = "Region for the demo resource group."
  type        = string
  default     = "uksouth"
}

variable "ci_token_lifetime_days" {
  description = "Days until the GitHub Actions team tokens expire. Re-run the bootstrap to rotate them."
  type        = number
  default     = 30
}
