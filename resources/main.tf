# One Terraform policy set per cloud, each read from <cloud>/policies in the
# GitHub repo. Merged policy changes reach HCP Terraform automatically.

data "tfe_github_app_installation" "this" {
  name = var.github_app_installation_name
}

resource "tfe_policy_set" "guardrails" {
  for_each = var.clouds

  name          = join("-", compact([var.policy_set_name_prefix, each.key, "guardrails"]))
  description   = "${upper(each.key)}: P1 allowed regions, P2 mandatory tags, P3 encryption at rest"
  kind          = "tfpolicy"
  policies_path = "${each.key}/policies"

  # Only changes to this cloud's policies trigger an update of its policy set.
  policy_update_patterns = ["${each.key}/policies/**"]

  vcs_repo {
    identifier                 = "${var.github_owner}/${var.github_repository}"
    branch                     = var.github_branch
    github_app_installation_id = data.tfe_github_app_installation.this.id
  }
}

# Enforce each policy set on workspaces tagged <tag key> = <cloud>,
# e.g. cloud = aws.
resource "tfe_tag_policy_set" "cloud" {
  for_each = tfe_policy_set.guardrails

  policy_set_id = each.value.id
  key           = var.workspace_tag_key
  value         = each.key
}
