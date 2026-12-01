data "azurerm_client_config" "current" {}

# ---------------------------------------------------------------------------
# HCP Terraform project and API-driven workspace (no VCS connection: the
# GitHub Actions pipeline uploads the configuration and creates runs).
# ---------------------------------------------------------------------------

resource "tfe_project" "demo" {
  name        = var.tfc_project
  description = "Terraform policy demo"
}

resource "tfe_workspace" "demo" {
  name              = var.workspace_name
  project_id        = tfe_project.demo.id
  description       = "Demo infrastructure deployed by GitHub Actions (API-driven)."
  terraform_version = var.terraform_version
  auto_apply        = false
  queue_all_runs    = false
}

resource "tfe_workspace_settings" "demo" {
  workspace_id   = tfe_workspace.demo.id
  execution_mode = "remote"
}

# ---------------------------------------------------------------------------
# Azure: demo resource group and dynamic provider credentials (OIDC).
# Separate identities for plan (read) and apply (write), both scoped to this
# workspace only and to the demo resource group only. No client secrets.
# ---------------------------------------------------------------------------

resource "azurerm_resource_group" "demo" {
  name     = "rg-tfpolicy-demo"
  location = var.azure_location

  tags = {
    owner       = "platform-team"
    cost_centre = "CC-1234"
    environment = "dev"
  }
}

locals {
  run_phases = {
    # Read-only. "Reader and Data Access" adds storage key listing, which
    # azurerm needs to refresh storage accounts.
    plan  = ["Reader", "Reader and Data Access"]
    apply = ["Contributor"]
  }

  role_assignments = merge([
    for phase, roles in local.run_phases : {
      for role in roles : "${phase}/${role}" => { phase = phase, role = role }
    }
  ]...)
}

resource "azuread_application" "tfc" {
  for_each     = local.run_phases
  display_name = "hcp-terraform-${var.workspace_name}-${each.key}"
}

resource "azuread_service_principal" "tfc" {
  for_each  = local.run_phases
  client_id = azuread_application.tfc[each.key].client_id
}

resource "azuread_application_federated_identity_credential" "tfc" {
  for_each       = local.run_phases
  application_id = azuread_application.tfc[each.key].id
  display_name   = "hcp-terraform-${each.key}"
  audiences      = ["api://AzureADTokenExchange"]
  issuer         = "https://app.terraform.io"
  subject        = "organization:${var.tfc_organization}:project:${tfe_project.demo.name}:workspace:${tfe_workspace.demo.name}:run_phase:${each.key}"
}

resource "azurerm_role_assignment" "tfc" {
  for_each             = local.role_assignments
  scope                = azurerm_resource_group.demo.id
  role_definition_name = each.value.role
  principal_id         = azuread_service_principal.tfc[each.value.phase].object_id
}

# Role assignments were originally keyed by phase only
moved {
  from = azurerm_role_assignment.tfc["plan"]
  to   = azurerm_role_assignment.tfc["plan/Reader and Data Access"]
}

moved {
  from = azurerm_role_assignment.tfc["apply"]
  to   = azurerm_role_assignment.tfc["apply/Contributor"]
}

locals {
  workspace_env = {
    TFC_AZURE_PROVIDER_AUTH   = "true"
    TFC_AZURE_PLAN_CLIENT_ID  = azuread_application.tfc["plan"].client_id
    TFC_AZURE_APPLY_CLIENT_ID = azuread_application.tfc["apply"].client_id
    ARM_SUBSCRIPTION_ID       = var.azure_subscription_id
    ARM_TENANT_ID             = data.azurerm_client_config.current.tenant_id
  }
}

resource "tfe_variable" "env" {
  for_each     = local.workspace_env
  workspace_id = tfe_workspace.demo.id
  category     = "env"
  key          = each.key
  value        = each.value
}

resource "tfe_variable" "resource_group_name" {
  workspace_id = tfe_workspace.demo.id
  category     = "terraform"
  key          = "resource_group_name"
  value        = azurerm_resource_group.demo.name
}

# ---------------------------------------------------------------------------
# Terraform policy set, read from the policies/ folder of the GitHub repo.
# Merged policy changes reach HCP Terraform automatically.
# ---------------------------------------------------------------------------

data "tfe_github_app_installation" "this" {
  name = var.github_app_installation_name
}

resource "tfe_policy_set" "guardrails" {
  name          = "azure-guardrails"
  description   = "P1 regions, P2 tags, P3 encryption at rest, P4 time-limited exceptions"
  kind          = "tfpolicy"
  policies_path = "policies"

  vcs_repo {
    identifier                 = "${var.github_owner}/${var.github_repository}"
    branch                     = "main"
    github_app_installation_id = data.tfe_github_app_installation.this.id
  }
}

resource "tfe_workspace_policy_set" "guardrails" {
  policy_set_id = tfe_policy_set.guardrails.id
  workspace_id  = tfe_workspace.demo.id
}

# P4: the exception register, reviewed in Git, shared with every policy as an input.
resource "tfe_policy_set_parameter" "exceptions" {
  policy_set_id = tfe_policy_set.guardrails.id
  key           = "exceptions"
  value         = jsonencode(jsondecode(file("${path.module}/../exceptions.json")))
}

# ---------------------------------------------------------------------------
# GitHub Actions -> HCP Terraform credentials.
#
# HCP Terraform does not accept GitHub OIDC tokens for its own API, so the
# pipeline uses team tokens with the least privilege each job needs:
#   - plan team:  can queue speculative plans only (pull requests)
#   - apply team: can apply, and its token is only released to the
#                 "hcp-apply" GitHub environment, limited to main
# Neither team can override policies: a person with "Manage policy overrides"
# has to approve a mandatory_overridable failure in HCP Terraform.
# Tokens expire after var.ci_token_lifetime_days.
# ---------------------------------------------------------------------------

locals {
  ci_teams = {
    plan  = "plan"
    apply = "apply"
  }
}

resource "tfe_team" "ci" {
  for_each   = local.ci_teams
  name       = "${var.workspace_name}-ci-${each.key}"
  visibility = "secret"
}

resource "tfe_team_access" "ci" {
  for_each     = local.ci_teams
  team_id      = tfe_team.ci[each.key].id
  workspace_id = tfe_workspace.demo.id

  permissions {
    runs              = each.value
    variables         = "none"
    state_versions    = "none"
    sentinel_mocks    = "none"
    workspace_locking = false
    run_tasks         = false
  }
}

resource "time_offset" "ci_token_expiry" {
  offset_days = var.ci_token_lifetime_days
}

resource "tfe_team_token" "ci" {
  for_each    = local.ci_teams
  team_id     = tfe_team.ci[each.key].id
  description = "GitHub Actions ${var.github_owner}/${var.github_repository} (${each.key})"
  expired_at  = time_offset.ci_token_expiry.rfc3339
}

resource "github_repository_environment" "apply" {
  repository  = var.github_repository
  environment = "hcp-apply"

  deployment_branch_policy {
    protected_branches     = false
    custom_branch_policies = true
  }
}

resource "github_repository_environment_deployment_policy" "main_only" {
  repository     = var.github_repository
  environment    = github_repository_environment.apply.environment
  branch_pattern = "main"
}

resource "github_actions_environment_secret" "apply_token" {
  repository  = var.github_repository
  environment = github_repository_environment.apply.environment
  secret_name = "TF_API_TOKEN"
  value       = tfe_team_token.ci["apply"].token
}

resource "github_actions_secret" "plan_token" {
  repository  = var.github_repository
  secret_name = "TF_API_TOKEN_PLAN"
  value       = tfe_team_token.ci["plan"].token
}

resource "github_actions_variable" "ci" {
  for_each = {
    TF_CLOUD_ORGANIZATION = var.tfc_organization
    TF_WORKSPACE          = tfe_workspace.demo.name
  }
  repository    = var.github_repository
  variable_name = each.key
  value         = each.value
}

# Renamed from the original resource addresses
moved {
  from = tfe_policy_set.shawbrook
  to   = tfe_policy_set.guardrails
}

moved {
  from = tfe_workspace_policy_set.shawbrook
  to   = tfe_workspace_policy_set.guardrails
}
