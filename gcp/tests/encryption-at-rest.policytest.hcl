policytest {
  targets = ["encryption-at-rest.policy.hcl"]
}

resource "google_storage_bucket" "pass_cmek" {
  attrs = {
    name       = "bucket-pass"
    encryption = [{ default_kms_key_name = "projects/p/locations/europe-west2/keyRings/kr/cryptoKeys/key" }]
  }
}

resource "google_storage_bucket" "fail_google_managed_key" {
  expect_failure = true
  attrs = {
    name       = "bucket-fail"
    encryption = []
  }
}

resource "google_compute_disk" "pass_cmek" {
  attrs = {
    name                = "disk-pass"
    disk_encryption_key = [{ kms_key_self_link = "projects/p/locations/europe-west2/keyRings/kr/cryptoKeys/key" }]
  }
}

resource "google_compute_disk" "fail_google_managed_key" {
  expect_failure = true
  attrs = {
    name = "disk-fail"
  }
}

resource "google_sql_database_instance" "pass_cmek" {
  attrs = {
    name                = "sql-pass"
    encryption_key_name = "projects/p/locations/europe-west2/keyRings/kr/cryptoKeys/key"
  }
}

resource "google_sql_database_instance" "fail_google_managed_key" {
  expect_failure = true
  attrs = {
    name = "sql-fail"
  }
}
