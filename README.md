# tfpolicy-demo

Custom guardrails written in **Terraform policy** (HCL), enforced by HCP Terraform on every run.

A generic Azure policy set with three guardrails most organisations enforce. It complements HashiCorp's [pre-written policy library](https://github.com/hashicorp/prewritten-terraform-policy-library).

| # | Requirement | Policy | Enforcement |
|---|---|---|---|
| P1 | Allowed regions only | [`allowed-regions.policy.hcl`](policies/allowed-regions.policy.hcl) | `mandatory` |
| P2 | Mandatory tags (owner, cost centre, environment) | [`mandatory-tags.policy.hcl`](policies/mandatory-tags.policy.hcl) | `mandatory` |
| P3 | Encryption at rest (Azure) | [`encryption-at-rest.policy.hcl`](policies/encryption-at-rest.policy.hcl) | `mandatory_overridable` |

## Layout

```
policies/        Terraform policy set (shared settings in config.policy.hcl)
tests/           tfpolicy tests for every policy
infra/           Azure demo configuration to run against the policy set
hcp-bootstrap/   Creates the policy set in HCP Terraform, connected to this repo
```

## How the pieces fit

```
terraform plan/apply ──► HCP Terraform workspace
                                 │ plan
                                 ▼
                         Terraform policy set (VCS: policies/)
                                 │ pass / override
                                 ▼
                         Azure
```

Only people with *Manage policy overrides* can approve `mandatory_overridable` failures in HCP Terraform, and every override is recorded.

## Setup

Prerequisites: Terraform 1.17+, the [tfpolicy CLI](https://developer.hashicorp.com/terraform/policy/install), `terraform login`, and the HCP Terraform GitHub App installed on the GitHub org with access to this repo.

```sh
# Test the policies locally
tfpolicy test --policies=policies --tests=tests

# Create the policy set
cd hcp-bootstrap
cp terraform.tfvars.example terraform.tfvars   # fill in
terraform init && terraform apply
```

## Live demo script

You need an HCP Terraform workspace with:

- Terraform version 1.17 or later
- Azure credentials (dynamic provider credentials recommended)
- the Terraform variable `resource_group_name` set to an existing resource group
- the policy set attached (Settings > Policy Sets in HCP Terraform)

`infra/` uses an empty `cloud {}` block, so point it at the workspace and run from your terminal:

```sh
cd infra
export TF_CLOUD_ORGANIZATION=<org> TF_WORKSPACE=<workspace>
terraform init
```

The starting state of `infra/main.tf` has the storage account tags and infrastructure encryption commented out.

1. **P2, blocked.** `terraform apply`. The `mandatory-tags` policy fails and lists the missing tags; the P3 failure also shows as overridable. See the results on the run page in HCP Terraform.
2. **P3, overridable.** Uncomment `tags = local.tags` (DEMO STEP 1) and apply again. Only P3 fails, so the run waits for an override. Override it in HCP Terraform with a comment; the apply then runs.
   Terraform policy evaluates policies again after the apply, and that apply-stage check can't be overridden, so the run ends *Errored* even though the resources were created.
3. **Optional, clean pass.** Uncomment `infrastructure_encryption_enabled = true` (DEMO STEP 2) and apply.
4. **Optional, P1.** Swap the identity's `location` lines to deploy it to `westus`; the region policy blocks it.
