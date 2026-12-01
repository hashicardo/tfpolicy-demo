# TEMPORARY: prints meta at each evaluation stage
resource_policy "azurerm_storage_account" "zz_debug_meta" {
  enforcement_level = "advisory"
  enforce {
    condition     = false
    error_message = "META ${core::jsonencode(meta)} INFRA ${core::jsonencode(core::try(attrs.infrastructure_encryption_enabled, "n/a"))}"
  }
}
