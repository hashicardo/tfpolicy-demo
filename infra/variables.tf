variable "resource_group_name" {
  description = "Resource group created by hcp-bootstrap. Set as a workspace variable."
  type        = string
}

variable "location" {
  description = "Azure region for the demo resources."
  type        = string
  default     = "uksouth"
}
