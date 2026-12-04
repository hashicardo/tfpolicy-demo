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
hcp-bootstrap/   One-off setup: HCP Terraform workspace, policy set, Azure identities, GitHub secrets
```

## How the pieces fit

```
terraform plan/apply ──► HCP Terraform workspace
                                 │ plan
                                 ▼
                         Terraform policy set (VCS: policies/)
                                 │ pass / override
                                 ▼
                         Azure (dynamic credentials, OIDC)
```

## Security

- **No long-lived cloud secrets.** HCP Terraform authenticates to Azure with dynamic provider credentials (OIDC). The plan identity can only read, the apply identity is Contributor on the demo resource group only, and both trust only this workspace.
- **Separation of duties.** Only people with *Manage policy overrides* can approve `mandatory_overridable` failures in HCP Terraform, and every override is recorded.
- **Bootstrap state is sensitive.** It's kept local and gitignored. In real use, store it in a locked-down HCP Terraform workspace.

## Setup

Prerequisites: Terraform 1.17+, the [tfpolicy CLI](https://developer.hashicorp.com/terraform/policy/install), `az login`, `terraform login`, the HCP Terraform GitHub App installed on the GitHub org with access to this repo, and `export GITHUB_TOKEN=$(gh auth token)`.

```sh
# Test the policies locally
tfpolicy test --policies=policies --tests=tests

# Bootstrap HCP Terraform, Azure and GitHub
cd hcp-bootstrap
cp terraform.tfvars.example terraform.tfvars   # fill in
terraform init && terraform apply
```

## Live demo script

`infra/` uses an empty `cloud {}` block, so point it at the workspace and run from your terminal:

```sh
cd infra
export TF_CLOUD_ORGANIZATION=<org> TF_WORKSPACE=tfpolicy-demo-azure
terraform init
```

The starting state of `infra/main.tf` has the storage account tags and infrastructure encryption commented out.

1. **P2, blocked.** `terraform apply`. The `mandatory-tags` policy fails and lists the missing tags; the P3 failure also shows as overridable. See the results on the run page in HCP Terraform.
2. **P3, overridable.** Uncomment `tags = local.tags` (DEMO STEP 1) and apply again. Only P3 fails, so the run waits for an override. Override it in HCP Terraform with a comment; the apply then runs.
   Terraform policy evaluates policies again after the apply, and that apply-stage check can't be overridden, so the run ends *Errored* even though the resources were created.
3. **Optional, clean pass.** Uncomment `infrastructure_encryption_enabled = true` (DEMO STEP 2) and apply.
4. **Optional, P1.** Swap the identity's `location` lines to deploy it to `westus`; the region policy blocks it.
