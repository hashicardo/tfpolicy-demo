locals {
  # Deterministic suffix so the name is known at plan time (and in policy messages)
  suffix = substr(sha1("${var.resource_group_name}-${data.azurerm_client_config.current.subscription_id}"), 0, 8)

  tags = {
    owner       = "platform-team"
    cost_centre = "CC-1234"
    environment = "dev"
  }
}

data "azurerm_client_config" "current" {}

# T2 / T3 / T4 - the resource the live demo changes.
resource "azurerm_storage_account" "demo" {
  name                     = "sttfpolicy${local.suffix}"
  resource_group_name      = var.resource_group_name
  location                 = var.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  min_tls_version          = "TLS1_2"

  # DEMO STEP 1 (T3, mandatory): uncomment the tags and push again.
  # tags = local.tags

  # DEMO STEP 2 (T4, mandatory_overridable): override the run in HCP Terraform,
  # or uncomment this line for a clean pass.
  # infrastructure_encryption_enabled = true
}

# T5 - deployed outside the approved regions under a time-limited exception.
# EXC-001 is live in exceptions.json; switch to EXC-002 (expired) to see the
# region policy block it again.
resource "azurerm_user_assigned_identity" "dr_test" {
  name                = "id-tfpolicy-dr-test"
  resource_group_name = var.resource_group_name
  location            = "westus"

  tags = merge(local.tags, {
    policy_exception = "EXC-001"
    # policy_exception = "EXC-002"
  })
}
