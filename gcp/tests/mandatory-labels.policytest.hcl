policytest {
  targets = ["mandatory-labels.policy.hcl"]
}

resource "google_storage_bucket" "pass_all_labels" {
  attrs = {
    name   = "bucket-pass"
    labels = { owner = "platform-team", cost_centre = "cc-1234", environment = "dev" }
  }
}

resource "google_storage_bucket" "pass_default_labels" {
  attrs = {
    name             = "bucket-default-labels"
    labels           = null
    terraform_labels = { owner = "platform-team", cost_centre = "cc-1234", environment = "prod" }
  }
}

resource "google_storage_bucket" "fail_no_labels" {
  expect_failure = true
  attrs = {
    name   = "bucket-nolabels"
    labels = null
  }
}

resource "google_compute_instance" "fail_missing_cost_centre" {
  expect_failure = true
  attrs = {
    name   = "vm-missing"
    labels = { owner = "platform-team", environment = "dev" }
  }
}

resource "google_compute_instance" "fail_blank_owner" {
  expect_failure = true
  attrs = {
    name   = "vm-blank"
    labels = { owner = " ", cost_centre = "cc-1234", environment = "dev" }
  }
}

resource "google_compute_disk" "fail_bad_environment" {
  expect_failure = true
  attrs = {
    name   = "disk-badenv"
    labels = { owner = "platform-team", cost_centre = "cc-1234", environment = "staging" }
  }
}
