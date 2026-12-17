policytest {
  targets = ["mandatory-tags.policy.hcl"]
}

resource "azurerm_storage_account" "pass_all_tags" {
  attrs = {
    name = "stpass"
    tags = { owner = "platform-team", cost_centre = "CC-1234", environment = "dev" }
  }
}

resource "azurerm_storage_account" "fail_no_tags" {
  expect_failure = true
  attrs = {
    name = "stnotags"
    tags = null
  }
}

resource "azurerm_resource_group" "fail_missing_cost_centre" {
  expect_failure = true
  attrs = {
    name     = "rg-missing"
    location = "uksouth"
    tags     = { owner = "platform-team", environment = "dev" }
  }
}

resource "azurerm_resource_group" "fail_blank_owner" {
  expect_failure = true
  attrs = {
    name     = "rg-blank"
    location = "uksouth"
    tags     = { owner = " ", cost_centre = "CC-1234", environment = "dev" }
  }
}

resource "azurerm_user_assigned_identity" "fail_bad_environment" {
  expect_failure = true
  attrs = {
    name = "id-badenv"
    tags = { owner = "platform-team", cost_centre = "CC-1234", environment = "staging" }
  }
}
