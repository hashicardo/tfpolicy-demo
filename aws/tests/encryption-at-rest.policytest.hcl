policytest {
  targets = ["encryption-at-rest.policy.hcl"]
}

resource "aws_ebs_volume" "pass_encrypted" {
  attrs = {
    encrypted = true
    tags      = { Name = "vol-pass" }
  }
}

resource "aws_ebs_volume" "fail_unencrypted" {
  expect_failure = true
  attrs = {
    encrypted = false
    tags      = { Name = "vol-fail" }
  }
}

resource "aws_db_instance" "pass_storage_encrypted" {
  attrs = {
    identifier        = "db-pass"
    storage_encrypted = true
  }
}

resource "aws_db_instance" "fail_storage_unencrypted" {
  expect_failure = true
  attrs = {
    identifier = "db-fail"
  }
}

resource "aws_efs_file_system" "pass_encrypted" {
  attrs = {
    creation_token = "efs-pass"
    encrypted      = true
  }
}

resource "aws_efs_file_system" "fail_unencrypted" {
  expect_failure = true
  attrs = {
    creation_token = "efs-fail"
    encrypted      = false
  }
}
