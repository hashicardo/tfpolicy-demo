policytest {
  targets = ["allowed-regions.policy.hcl"]
}

# EXC-100 is live, EXC-200 expired in 2020, EXC-300 does not cover allowed-regions
inputs {
  exceptions = "{\"EXC-100\":{\"policies\":[\"allowed-regions\",\"encryption-at-rest\"],\"expires\":\"2099-12-31T00:00:00Z\",\"approved_by\":\"test\",\"ticket\":\"SEC-1\"},\"EXC-200\":{\"policies\":[\"allowed-regions\",\"encryption-at-rest\"],\"expires\":\"2020-01-01T00:00:00Z\",\"approved_by\":\"test\",\"ticket\":\"SEC-2\"},\"EXC-300\":{\"policies\":[\"mandatory-tags\"],\"expires\":\"2099-12-31T00:00:00Z\",\"approved_by\":\"test\",\"ticket\":\"SEC-3\"}}"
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

resource "azurerm_user_assigned_identity" "pass_live_exception" {
  attrs = {
    name     = "id-exception"
    location = "westus"
    tags     = { policy_exception = "EXC-100" }
  }
}

resource "azurerm_user_assigned_identity" "fail_expired_exception" {
  expect_failure = true
  attrs = {
    name     = "id-expired"
    location = "westus"
    tags     = { policy_exception = "EXC-200" }
  }
}

resource "azurerm_user_assigned_identity" "fail_exception_wrong_policy" {
  expect_failure = true
  attrs = {
    name     = "id-wrong-policy"
    location = "westus"
    tags     = { policy_exception = "EXC-300" }
  }
}

resource "azurerm_user_assigned_identity" "fail_unknown_exception" {
  expect_failure = true
  attrs = {
    name     = "id-unknown"
    location = "westus"
    tags     = { policy_exception = "EXC-999" }
  }
}
