# tfpolicy-demo

Custom guardrails written in **Terraform policy** (HCL), enforced by HCP Terraform on every run, with the results shown directly in GitHub Actions.

It shows four custom policies that complement the [pre-written policy library](https://github.com/hashicorp/prewritten-terraform-policy-library):

| # | Requirement | Policy | Enforcement |
|---|---|---|---|
| P1 | Allowed regions only | [`allowed-regions.policy.hcl`](policies/allowed-regions.policy.hcl) | `mandatory` |
| P2 | Mandatory tags (owner, cost centre, environment) | [`mandatory-tags.policy.hcl`](policies/mandatory-tags.policy.hcl) | `mandatory` |
| P3 | Encryption at rest (Azure) | [`encryption-at-rest.policy.hcl`](policies/encryption-at-rest.policy.hcl) | `mandatory_overridable` |
| P4 | Time-limited exceptions | [`policy-exceptions.policy.hcl`](policies/policy-exceptions.policy.hcl) + [`exceptions.json`](exceptions.json) | `advisory` |

## Layout

```
policies/        Terraform policy set (shared settings in config.policy.hcl)
tests/           tfpolicy tests for every policy
exceptions.json  P4 exception register, reviewed by pull request
infra/           Azure demo configuration the pipeline deploys
hcp-bootstrap/   One-off setup: HCP Terraform workspace, policy set, Azure identities, GitHub secrets
.github/         Pipeline: API-driven runs with policy results as annotations, job summary and PR comment
```

## How the pieces fit

```
git push ──► GitHub Actions ──(team token)──► HCP Terraform workspace (API-driven)
                 ▲                                   │ plan
                 │                                   ▼
                 └── annotations, summary,     Terraform policy set (VCS: policies/)
                     PR comment                      │ pass / override
                                                     ▼
                                              Azure (dynamic credentials, OIDC)
```

### Time-limited exceptions (P4)

1. Add an entry to `exceptions.json` (policies it covers, `expires`, approver, ticket) through a pull request.
2. Tag the resource with `policy_exception = "<ID>"`.
3. The covered policies accept the resource until `expires`. After that date the normal failure returns automatically, and the advisory policy warns 14 days before expiry.

`exceptions.json` reaches HCP Terraform as the `exceptions` policy set parameter (set by `hcp-bootstrap`).

## Security

- **No long-lived cloud secrets.** HCP Terraform authenticates to Azure with dynamic provider credentials (OIDC). The plan identity can only read, the apply identity is Contributor on the demo resource group only, and both trust only this workspace.
- **Least-privilege pipeline tokens.** HCP Terraform does not accept GitHub OIDC tokens, so the pipeline uses team tokens that expire (30 days by default):
  - `TF_API_TOKEN_PLAN` (repo secret): can queue speculative plans only.
  - `TF_API_TOKEN` (secret of the `hcp-apply` environment, released only to `main`): can apply.
- **Separation of duties.** Neither CI team can override policies; a person with *Manage policy overrides* approves `mandatory_overridable` failures in HCP Terraform, and the override is recorded.
- **Hardened workflow.** `pull_request` (not `pull_request_target`), fork PRs skipped, read-only default permissions, actions pinned to commit SHAs, and the token is only exposed to the step that needs it.
- **Bootstrap state contains the team tokens.** It's kept local and gitignored. In real use, store it in a locked-down HCP Terraform workspace.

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

The starting state of `infra/main.tf` has the storage account tags and infrastructure encryption commented out.

1. **P2, blocked.** Make any change under `infra/` (or run the workflow manually) and push to `main`. The *Apply* job fails with a `mandatory-tags` error annotation listing the missing tags. The P3 failure also shows as a warning.
2. **P3, overridable.** Uncomment `tags = local.tags` (DEMO STEP 1) and push. Only P3 fails, so the run pauses with *Override required*. The job keeps waiting and links to the run. Override it in HCP Terraform with a comment; the job continues and the apply completes.
3. **Optional, clean pass.** Uncomment `infrastructure_encryption_enabled = true` (DEMO STEP 2) and push.
4. **Optional, P4.** Throughout, the identity in `westus` is allowed by exception `EXC-001`. Switch it to `EXC-002` (expired) to see the region policy block it again.

Open a pull request instead of pushing to `main` to get the same results as a speculative plan with a PR comment.
