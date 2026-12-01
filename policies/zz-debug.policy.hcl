# TEMPORARY: prints meta at each evaluation stage
resource_policy "azurerm_storage_account" "zz_debug_meta" {
  enforcement_level = "advisory"
  enforce {
    condition     = false
    error_message = "OP=${core::try(meta.operation, "n/a")} STAGE=${core::try(meta.stage, "n/a")} PHASE=${core::try(meta.run_phase, "n/a")} PATH=${core::try(meta.module_path, "n/a")} INFRA=${core::try(core::jsonencode(attrs.infrastructure_encryption_enabled), "n/a")} ID=${core::try(attrs.id, "unknown")}"
  }
}
