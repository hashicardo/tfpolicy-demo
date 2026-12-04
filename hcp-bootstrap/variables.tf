variable "tfc_organization" {
  description = "HCP Terraform organization."
  type        = string
}

variable "policy_set_name" {
  description = "Name of the policy set in HCP Terraform."
  type        = string
  default     = "azure-guardrails"
}

variable "github_owner" {
  description = "GitHub organization or user that owns the policy repository."
  type        = string
}

variable "github_repository" {
  description = "Name of the policy repository."
  type        = string
  default     = "tfpolicy-demo"
}

variable "github_app_installation_name" {
  description = "Name of the HCP Terraform GitHub App installation with access to the repository."
  type        = string
}
