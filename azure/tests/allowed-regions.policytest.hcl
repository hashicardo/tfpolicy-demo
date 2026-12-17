policytest {
  targets = ["allowed-regions.policy.hcl"]
}

resource "azurerm_resource_group" "pass_uksouth" {
  attrs = {
    name     = "rg-pass"
    location = "uksouth"
  }
}

resource "azurerm_user_assigned_identity" "pass_display_name_region" {
  attrs = {
    name                = "id-pass"
    resource_group_name = "rg-pass"
    location            = "UK West"
  }
}

resource "azurerm_storage_account" "fail_westeurope" {
  expect_failure = true
  attrs = {
    name     = "stfail"
    location = "westeurope"
  }
}

resource "azurerm_user_assigned_identity" "fail_westus" {
  expect_failure = true
  attrs = {
    name     = "id-westus"
    location = "westus"
  }
}
