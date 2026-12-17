policytest {
  targets = ["allowed-regions.policy.hcl"]
}

resource "google_compute_subnetwork" "pass_region" {
  attrs = {
    name   = "subnet-pass"
    region = "europe-west2"
  }
}

resource "google_storage_bucket" "pass_location_upper_case" {
  attrs = {
    name     = "bucket-pass"
    location = "EUROPE-WEST2"
  }
}

resource "google_compute_instance" "pass_zone" {
  attrs = {
    name = "vm-pass"
    zone = "europe-west1-b"
  }
}

resource "google_compute_network" "pass_global_resource" {
  attrs = {
    name = "vpc-pass"
  }
}

resource "google_compute_subnetwork" "fail_region" {
  expect_failure = true
  attrs = {
    name   = "subnet-fail"
    region = "us-central1"
  }
}

resource "google_storage_bucket" "fail_multi_region" {
  expect_failure = true
  attrs = {
    name     = "bucket-fail"
    location = "US"
  }
}

resource "google_compute_instance" "fail_zone" {
  expect_failure = true
  attrs = {
    name = "vm-fail"
    zone = "us-east1-c"
  }
}
