# Upgrading

How to bring a cluster repo that was created from this template up to a newer version of it.

## Versions

Releases are git tags named `vMAJOR.MINOR.PATCH`.

- A new **major** version has a breaking change: applying it without the steps in this file would replace or delete something a running cluster depends on.
- Minor and patch versions are safe to merge and apply as they are.

`cluster/terraform.tfvars` records the major version a cluster is on, as `template_major_version`. `tofu plan` fails when that number differs from the one the code expects, so a merge that crosses a major version cannot be applied by accident. A `terraform.tfvars` from before v2 has no `template_major_version` at all, and the plan fails on that too.

## How to upgrade

Upgrade one major version at a time. Do not skip one, even when you are several behind: each section below assumes the one before it is finished.

1. Find your current version: `template_major_version` in `cluster/terraform.tfvars`, or v1 if it isn't there.
1. Merge the newest tag of your current major version, and apply it.

   ```shell
   git fetch upstream --tags
   git merge v1.4.2   # the newest v1 tag
   ```

   With `git subtree`, pull the tag instead: `git subtree pull --prefix <dir> upstream v1.4.2`.

1. Merge the first tag of the next major version (`v2.0.0`), and follow that version's section below. Its first step sets `template_major_version`.
1. Repeat until you are on the newest major version, then merge its newest tag.

[fluxcd-template](https://github.com/devopscoop/fluxcd-template) is versioned the same way and has its own `UPGRADING.md`. Where a step needs the other repo, the section says which version.

## v2

**Breaking change:** every IAM role is now named `<cluster_name>-<name>` (`project1-dev-cert-manager` instead of `cert-manager`), so several clusters can share one AWS account. Renaming an IAM role replaces it, and a running pod keeps the role ARN it started with, so the old and new roles have to exist side by side while fluxcd-template switches over.

Needs fluxcd-template v2.

1. In `cluster/terraform.tfvars`, set:

   ```hcl
   template_major_version     = 2
   keep_unprefixed_iam_roles  = true
   create_cni_ipv6_iam_policy = true
   ```

   `create_cni_ipv6_iam_policy` is new in v2. Your cluster already owns the account-level `AmazonEKS_CNI_IPv6_Policy`, so it stays `true`.

1. Open the pull request and read the plan before merging. It must:

   - add the prefixed roles and the `<cluster_name>-karpenter-role-switchover` policy
   - update the old Karpenter controller policy in place
   - destroy or replace **nothing**: no role, no SQS queue, no EventBridge rule

   If the plan destroys anything, stop. Do not apply it.

1. Apply.
1. Upgrade your fluxcd repo to fluxcd-template v2, which points the `eks.amazonaws.com/role-arn` annotations and the EC2NodeClass `spec.role` at the prefixed names.
1. Restart the workloads that use the roles. A changed annotation does not restart pods.
1. Wait for Karpenter to replace its nodes. The EC2NodeClass role change drifts them, and Karpenter replaces them within its disruption budgets.
1. Check that nothing still uses the old roles:

   - no EC2 instance still runs with the `karpenter-node` role
   - `RoleLastUsed` on each old role has stopped moving (`aws iam get-role --role-name cert-manager --query Role.RoleLastUsed`)

1. Set `keep_unprefixed_iam_roles = false` and apply. The plan destroys the old roles and the switchover policy, and nothing else.

A second cluster in the same AWS account is a new cluster, not an upgrade: it sets `keep_unprefixed_iam_roles = false`, and `create_cni_ipv6_iam_policy = false` because the first cluster owns that policy.
