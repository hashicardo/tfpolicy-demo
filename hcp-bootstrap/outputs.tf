output "policy_set_url" {
  value = "https://app.terraform.io/app/${var.tfc_organization}/settings/policy-sets/${tfe_policy_set.guardrails.id}"
}
