# Upgrading

How to bring a cluster repo that was created from this template up to a newer version of it.

## Two kinds of update

- **No breaking change:** merge the template into your repo and apply. Nothing else to do.
- **Breaking change:** applying it as it is would replace or delete something a running cluster depends on. Follow the steps for it in this file, then carry on.

Breaking changes are numbered, and the commit that brings one in is tagged with its number: `v2`, `v3` and so on. `v1` is the template before the first one. This file has a section for each.

`cluster/template-version.auto.tfvars` records which breaking change your cluster is up to, as `template_major_version`. `tofu plan` fails when that number differs from the one the code expects, so a merge that brings in a breaking change cannot be applied by accident. The template does not contain that file, so merging the template never changes it. A cluster from before v2 has no such file, and counts as v1.

## How to upgrade

1. Find the number your cluster is on: `template_major_version` in `cluster/template-version.auto.tfvars`, or 1 if the file isn't there.
1. Find the newest breaking change:

   ```shell
   git fetch upstream --tags
   git tag --list 'v[0-9]*' --sort=-v:refname | head -n 1
   ```

1. If the two match, merge `upstream/main` and apply. You are done.

   With `git subtree`: `git subtree pull --prefix <dir> upstream main`.

1. If they don't, merge the tag after yours (`v2` when you are on 1) and follow its section below. Then go back to step 1.

   With `git subtree`: `git subtree pull --prefix <dir> upstream v2`.

Take the breaking changes one at a time, in order, even when you are several behind: each section assumes the one before it is finished.

If you merged `upstream/main` too early, the plan on your pull request fails with a message that names this file. Nothing is applied. Close the pull request and start from step 1.

[fluxcd-template](https://github.com/devopscoop/fluxcd-template) numbers its breaking changes the same way and has its own `UPGRADING.md`. Where a step needs the other repo, the section says which tag.

## v2

**Breaking change:** every IAM role is now named `<cluster_name>-<name>` (`project1-dev-cert-manager` instead of `cert-manager`), so several clusters can share one AWS account. Renaming an IAM role replaces it, and a running pod keeps the role ARN it started with, so the old and new roles have to exist side by side while fluxcd-template switches over.

Goes together with fluxcd-template `v2`.

1. Create `cluster/template-version.auto.tfvars` with:

   ```hcl
   # The breaking change of aws-eks-template this cluster is up to. Only change
   # it when UPGRADING.md tells you to.
   template_major_version = 2
   ```

1. In `cluster/terraform.tfvars`, set `keep_unprefixed_iam_roles = true`. Merging `v2` added it as `false`, which would delete the old roles straight away.

   It also added `create_cni_ipv6_iam_policy = true`. Leave it: your cluster already owns the account-level `AmazonEKS_CNI_IPv6_Policy`.

1. Open the pull request and read the plan before merging. It must:

   - add the prefixed roles and the `<cluster_name>-karpenter-role-switchover` policy
   - update the old Karpenter controller policy in place
   - destroy or replace **nothing**: no role, no SQS queue, no EventBridge rule

   If the plan destroys anything, stop. Do not apply it.

1. Apply.
1. Take your fluxcd repo through `v2` in fluxcd-template's `UPGRADING.md`, which points the `eks.amazonaws.com/role-arn` annotations and the EC2NodeClass `spec.role` at the prefixed names.
1. Restart the workloads that use the roles. A changed annotation does not restart pods.
1. Wait for Karpenter to replace its nodes. The EC2NodeClass role change drifts them, and Karpenter replaces them within its disruption budgets.
1. Check that nothing still uses the old roles:

   - no EC2 instance still runs with the `karpenter-node` role
   - `RoleLastUsed` on each old role has stopped moving (`aws iam get-role --role-name cert-manager --query Role.RoleLastUsed`)

1. Set `keep_unprefixed_iam_roles = false` and apply. The plan destroys the old roles and the switchover policy, and nothing else.

A second cluster in the same AWS account is a new cluster, not an upgrade: it sets `keep_unprefixed_iam_roles = false`, and `create_cni_ipv6_iam_policy = false` because the first cluster owns that policy.
