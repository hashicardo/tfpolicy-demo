output "workspace_url" {
  value = "https://app.terraform.io/app/${var.tfc_organization}/workspaces/${tfe_workspace.demo.name}"
}

output "policy_set_url" {
  value = "https://app.terraform.io/app/${var.tfc_organization}/settings/policy-sets/${tfe_policy_set.guardrails.id}"
}

output "resource_group" {
  value = azurerm_resource_group.demo.name
}

output "ci_tokens_expire_at" {
  value = time_offset.ci_token_expiry.rfc3339
}
