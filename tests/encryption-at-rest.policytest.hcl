policytest {
  targets = ["encryption-at-rest.policy.hcl"]
}

inputs {
  exceptions = "{\"EXC-100\":{\"policies\":[\"allowed-regions\",\"encryption-at-rest\"],\"expires\":\"2099-12-31T00:00:00Z\",\"approved_by\":\"test\",\"ticket\":\"SEC-1\"},\"EXC-200\":{\"policies\":[\"allowed-regions\",\"encryption-at-rest\"],\"expires\":\"2020-01-01T00:00:00Z\",\"approved_by\":\"test\",\"ticket\":\"SEC-2\"},\"EXC-300\":{\"policies\":[\"mandatory-tags\"],\"expires\":\"2099-12-31T00:00:00Z\",\"approved_by\":\"test\",\"ticket\":\"SEC-3\"}}"
}

resource "azurerm_storage_account" "pass_infrastructure_encryption" {
  attrs = {
    name                              = "stpass"
    infrastructure_encryption_enabled = true
  }
}

resource "azurerm_storage_account" "fail_infrastructure_encryption_off" {
  expect_failure = true
  attrs = {
    name                              = "stfail"
    infrastructure_encryption_enabled = false
  }
}

resource "azurerm_storage_account" "pass_live_exception" {
  attrs = {
    name                              = "stexception"
    infrastructure_encryption_enabled = false
    tags                              = { policy_exception = "EXC-100" }
  }
}

resource "azurerm_storage_account" "fail_expired_exception" {
  expect_failure = true
  attrs = {
    name                              = "stexpired"
    infrastructure_encryption_enabled = false
    tags                              = { policy_exception = "EXC-200" }
  }
}

resource "azurerm_managed_disk" "pass_cmk" {
  attrs = {
    name                   = "disk-pass"
    disk_encryption_set_id = "/subscriptions/0000/resourceGroups/rg/providers/Microsoft.Compute/diskEncryptionSets/des"
  }
}

resource "azurerm_managed_disk" "fail_platform_key" {
  expect_failure = true
  attrs = {
    name = "disk-fail"
  }
}

resource "azurerm_mssql_database" "pass_tde_default" {
  attrs = {
    name = "sqldb-pass"
  }
}

resource "azurerm_mssql_database" "fail_tde_disabled" {
  expect_failure = true
  attrs = {
    name                                = "sqldb-fail"
    transparent_data_encryption_enabled = false
  }
}
