variable "tfc_organization" {
  description = "HCP Terraform organization."
  type        = string
}

variable "clouds" {
  description = "Policy sets to create, one per folder in this repository."
  type        = set(string)
  default     = ["azure", "aws", "gcp"]

  validation {
    condition     = length(setsubtract(var.clouds, ["azure", "aws", "gcp"])) == 0
    error_message = "Allowed values are azure, aws and gcp."
  }
}

variable "policy_set_name_prefix" {
  description = "Policy sets are named <prefix>-<cloud>-guardrails, or <cloud>-guardrails when empty."
  type        = string
  default     = ""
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

variable "github_branch" {
  description = "Branch the policy sets read from."
  type        = string
  default     = "main"
}

variable "github_app_installation_name" {
  description = "Name of the HCP Terraform GitHub App installation with access to the repository."
  type        = string
}

variable "workspace_tag_key" {
  description = "Workspace tag key used to scope the policy sets. A workspace tagged <key> = <cloud> gets that cloud's policy set."
  type        = string
  default     = "cloud"
}
