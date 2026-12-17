policytest {
  targets = ["mandatory-tags.policy.hcl"]
}

resource "aws_s3_bucket" "pass_all_tags" {
  attrs = {
    bucket = "bucket-pass"
    tags   = { owner = "platform-team", cost_centre = "CC-1234", environment = "dev" }
  }
}

resource "aws_s3_bucket" "pass_default_tags" {
  attrs = {
    bucket   = "bucket-default-tags"
    tags     = null
    tags_all = { owner = "platform-team", cost_centre = "CC-1234", environment = "prod" }
  }
}

resource "aws_s3_bucket" "fail_no_tags" {
  expect_failure = true
  attrs = {
    bucket = "bucket-notags"
    tags   = null
  }
}

resource "aws_instance" "fail_missing_cost_centre" {
  expect_failure = true
  attrs = {
    tags = { Name = "vm-missing", owner = "platform-team", environment = "dev" }
  }
}

resource "aws_instance" "fail_blank_owner" {
  expect_failure = true
  attrs = {
    tags = { Name = "vm-blank", owner = " ", cost_centre = "CC-1234", environment = "dev" }
  }
}

resource "aws_iam_role" "fail_bad_environment" {
  expect_failure = true
  attrs = {
    name = "role-badenv"
    tags = { owner = "platform-team", cost_centre = "CC-1234", environment = "staging" }
  }
}
