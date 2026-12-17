# tfpolicy-demo

Custom guardrails written in **Terraform policy** (HCL), enforced by HCP Terraform on every run.

The repo has one policy set per cloud. Each has the same three guardrails most organisations enforce. They complement HashiCorp's [pre-written policy library](https://github.com/hashicorp/prewritten-terraform-policy-library).

| # | Requirement | Enforcement | Azure | AWS | GCP |
|---|---|---|---|---|---|
| P1 | Allowed regions only | `mandatory` | [`allowed-regions`](azure/policies/allowed-regions.policy.hcl) | [`allowed-regions`](aws/policies/allowed-regions.policy.hcl) | [`allowed-regions`](gcp/policies/allowed-regions.policy.hcl) |
| P2 | Mandatory tags/labels (owner, cost centre, environment) | `mandatory` | [`mandatory-tags`](azure/policies/mandatory-tags.policy.hcl) | [`mandatory-tags`](aws/policies/mandatory-tags.policy.hcl) | [`mandatory-labels`](gcp/policies/mandatory-labels.policy.hcl) |
| P3 | Encryption at rest | `mandatory_overridable` | [`encryption-at-rest`](azure/policies/encryption-at-rest.policy.hcl) | [`encryption-at-rest`](aws/policies/encryption-at-rest.policy.hcl) | [`encryption-at-rest`](gcp/policies/encryption-at-rest.policy.hcl) |

What each policy checks per cloud:

| | Azure | AWS | GCP |
|---|---|---|---|
| P1 default regions | `uksouth`, `ukwest` | `eu-west-2`, `eu-west-1` | `europe-west2`, `europe-west1` |
| P1 checks | `location` | `region` (AWS provider v6+) | `region`, `location` or `zone` |
| P2 checks | `tags` | `tags_all` (includes `default_tags`), then `tags` | `terraform_labels` (includes `default_labels`), then `labels` |
| P3 checks | Storage account infrastructure encryption, managed disk CMK, SQL TDE not disabled | EBS volume, RDS instance and EFS file system encrypted | CMEK on storage buckets, compute disks and Cloud SQL instances |

Regions, required tags, allowed environments and the P3 enforcement level are `input` blocks with defaults, so you can change them per policy set without editing the code.

## Layout

```
azure/policies/   Azure policy set (shared settings in config.policy.hcl)
azure/tests/      tfpolicy tests for the Azure policies
aws/policies/     AWS policy set
aws/tests/
gcp/policies/     GCP policy set
gcp/tests/
```

Each `<cloud>/policies` folder is a self-contained policy set. Its `config.policy.hcl` declares only that cloud's provider.

## Test locally

Prerequisite: the [tfpolicy CLI](https://developer.hashicorp.com/terraform/policy/install).

```sh
tfpolicy test --policies=azure/policies --tests=azure/tests
tfpolicy test --policies=aws/policies   --tests=aws/tests
tfpolicy test --policies=gcp/policies   --tests=gcp/tests
```

## Use in HCP Terraform

Create one policy set per cloud, connected to this repo through VCS:

1. **Settings > Policy sets > Connect a new policy set**, choose **Terraform policy**, then pick this repository.
2. Set **Policies path** to `azure/policies`, `aws/policies` or `gcp/policies`.
3. Apply it globally, or to the projects or workspaces that use that cloud.

Workspaces need Terraform 1.17 or later. Only people with *Manage policy overrides* can approve `mandatory_overridable` (P3) failures, and every override is recorded.
