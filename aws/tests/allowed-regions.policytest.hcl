policytest {
  targets = ["allowed-regions.policy.hcl"]
}

resource "aws_s3_bucket" "pass_eu_west_2" {
  attrs = {
    bucket = "bucket-pass"
    region = "eu-west-2"
  }
}

resource "aws_iam_role" "pass_global_resource" {
  attrs = {
    name = "role-pass"
  }
}

resource "aws_s3_bucket" "fail_us_east_1" {
  expect_failure = true
  attrs = {
    bucket = "bucket-fail"
    region = "us-east-1"
  }
}

resource "aws_instance" "fail_eu_central_1" {
  expect_failure = true
  attrs = {
    region = "eu-central-1"
    tags   = { Name = "vm-fail" }
  }
}
