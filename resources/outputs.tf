output "policy_set_urls" {
  description = "Policy set settings pages in HCP Terraform, by cloud."
  value = {
    for cloud, ps in tfe_policy_set.guardrails :
    cloud => "https://app.terraform.io/app/${var.tfc_organization}/settings/policy-sets/${ps.id}"
  }
}
