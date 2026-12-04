# Terraform policy set, read from the policies/ folder of the GitHub repo.
# Merged policy changes reach HCP Terraform automatically.
#
# The policy set is not attached to anything: attach it to workspaces or
# projects in HCP Terraform (Settings > Policy Sets) for each demo.

data "tfe_github_app_installation" "this" {
  name = var.github_app_installation_name
}

resource "tfe_policy_set" "guardrails" {
  name          = var.policy_set_name
  description   = "P1 allowed regions, P2 mandatory tags, P3 encryption at rest"
  kind          = "tfpolicy"
  policies_path = "policies"

  vcs_repo {
    identifier                 = "${var.github_owner}/${var.github_repository}"
    branch                     = "main"
    github_app_installation_id = data.tfe_github_app_installation.this.id
  }
}
