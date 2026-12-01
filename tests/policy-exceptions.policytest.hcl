policytest {
  targets = ["policy-exceptions.policy.hcl"]
}

inputs {
  exceptions = "{\"EXC-100\":{\"policies\":[\"allowed-regions\",\"encryption-at-rest\"],\"expires\":\"2099-12-31T00:00:00Z\",\"approved_by\":\"test\",\"ticket\":\"SEC-1\"},\"EXC-200\":{\"policies\":[\"allowed-regions\",\"encryption-at-rest\"],\"expires\":\"2020-01-01T00:00:00Z\",\"approved_by\":\"test\",\"ticket\":\"SEC-2\"},\"EXC-300\":{\"policies\":[\"mandatory-tags\"],\"expires\":\"2099-12-31T00:00:00Z\",\"approved_by\":\"test\",\"ticket\":\"SEC-3\"}}"
}

resource "azurerm_user_assigned_identity" "pass_live_exception" {
  attrs = {
    name = "id-live"
    tags = { policy_exception = "EXC-100" }
  }
}

resource "azurerm_user_assigned_identity" "pass_no_exception_tag" {
  attrs = {
    name = "id-none"
    tags = { owner = "platform-team" }
  }
}

resource "azurerm_user_assigned_identity" "fail_expired_exception" {
  expect_failure = true
  attrs = {
    name = "id-expired"
    tags = { policy_exception = "EXC-200" }
  }
}

resource "azurerm_user_assigned_identity" "fail_unknown_exception" {
  expect_failure = true
  attrs = {
    name = "id-unknown"
    tags = { policy_exception = "EXC-999" }
  }
}
