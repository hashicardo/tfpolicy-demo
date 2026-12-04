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

# P2 / P3 - the resource the live demo changes.
resource "azurerm_storage_account" "demo" {
  name                     = "sttfpolicy${local.suffix}"
  resource_group_name      = var.resource_group_name
  location                 = var.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  min_tls_version          = "TLS1_2"

  # DEMO STEP 1 (P2, mandatory): uncomment the tags and push again.
  # tags = local.tags

  # DEMO STEP 2 (P3, mandatory_overridable): override the run in HCP Terraform,
  # or uncomment this line for a clean pass.
  # infrastructure_encryption_enabled = true
}

# P1 - swap the location lines to deploy outside the approved regions.
resource "azurerm_user_assigned_identity" "demo" {
  name                = "id-tfpolicy-demo"
  resource_group_name = var.resource_group_name
  location            = var.location
  # location            = "westus"

  tags = local.tags
}
