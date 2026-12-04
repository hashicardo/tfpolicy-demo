policytest {
  targets = ["encryption-at-rest.policy.hcl"]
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
