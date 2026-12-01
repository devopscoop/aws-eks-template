################################################################################
# IAM role names
#
# Every IAM role this repo creates is named "<cluster_name>-<name>", so several
# clusters can share one AWS account. The roles used to have static names
# (cert-manager, karpenter-node, ...). Renaming an IAM role replaces it, and a
# running pod keeps the role ARN it started with, so a cluster created with the
# old names switches over in three steps:
#
#   1. Set keep_unprefixed_iam_roles = true in terraform.tfvars and apply. The
#      plan must only add the prefixed roles and update the Karpenter
#      controller policy in place: no role is destroyed or replaced.
#   2. In fluxcd-template, point the eks.amazonaws.com/role-arn annotations
#      and the EC2NodeClass spec.role at the prefixed names. Restart the
#      workloads that use the roles, since an annotation change alone does not
#      restart pods, and wait for Karpenter to replace its nodes (the role
#      change drifts them).
#   3. Set keep_unprefixed_iam_roles = false and apply, which deletes the old
#      roles. Check first that nothing still uses them: no node launched with
#      karpenter-node, and RoleLastUsed on each old role has stopped moving.
#
# A new cluster never has the old names; it leaves the variable false. Two
# clusters in one account cannot both have it true.
#
# Each role module is instantiated once per entry in this map: "current" is
# the role everything else refers to, "legacy" is the old name.
################################################################################

locals {
  iam_role_name_prefixes = merge(
    { current = "${local.name}-" },
    var.keep_unprefixed_iam_roles ? { legacy = "" } : {},
  )
}

# The roles in state from before the rename are the "legacy" instances. With
# keep_unprefixed_iam_roles off they have no home and are destroyed, which is
# the disruptive one-step rename. The moved blocks do nothing on a cluster
# that never had the old names. The CNPG database roles (cnpg-backups.tf)
# need none: their old roles keep their existing keys.

moved {
  from = module.aws_load_balancer_controller_irsa
  to   = module.aws_load_balancer_controller_irsa["legacy"]
}

moved {
  from = module.cert_manager_irsa[0]
  to   = module.cert_manager_irsa["legacy"]
}

moved {
  from = module.external_dns_irsa[0]
  to   = module.external_dns_irsa["legacy"]
}

moved {
  from = module.image_reflector_controller_irsa[0]
  to   = module.image_reflector_controller_irsa["legacy"]
}

moved {
  from = module.tempo_irsa[0]
  to   = module.tempo_irsa["legacy"]
}

moved {
  from = module.woodpecker_cache_irsa[0]
  to   = module.woodpecker_cache_irsa["legacy"]
}

moved {
  from = module.harbor_registry_irsa[0]
  to   = module.harbor_registry_irsa["legacy"]
}

moved {
  from = module.harbor_core_irsa[0]
  to   = module.harbor_core_irsa["legacy"]
}

# Karpenter: the old controller role, node role and access entry become the
# "legacy" instance, but the interruption queue and its EventBridge rules were
# already cluster-prefixed and belong to "current", so they move on again.
# These are instance addresses on purpose: a move out of the whole resource is
# rejected while the "legacy" module instance still declares it.

moved {
  from = module.karpenter
  to   = module.karpenter["legacy"]
}

moved {
  from = module.karpenter["legacy"].aws_sqs_queue.this[0]
  to   = module.karpenter["current"].aws_sqs_queue.this[0]
}

moved {
  from = module.karpenter["legacy"].aws_sqs_queue_policy.this[0]
  to   = module.karpenter["current"].aws_sqs_queue_policy.this[0]
}

moved {
  from = module.karpenter["legacy"].aws_cloudwatch_event_rule.this["health_event"]
  to   = module.karpenter["current"].aws_cloudwatch_event_rule.this["health_event"]
}

moved {
  from = module.karpenter["legacy"].aws_cloudwatch_event_target.this["health_event"]
  to   = module.karpenter["current"].aws_cloudwatch_event_target.this["health_event"]
}

moved {
  from = module.karpenter["legacy"].aws_cloudwatch_event_rule.this["spot_interrupt"]
  to   = module.karpenter["current"].aws_cloudwatch_event_rule.this["spot_interrupt"]
}

moved {
  from = module.karpenter["legacy"].aws_cloudwatch_event_target.this["spot_interrupt"]
  to   = module.karpenter["current"].aws_cloudwatch_event_target.this["spot_interrupt"]
}

moved {
  from = module.karpenter["legacy"].aws_cloudwatch_event_rule.this["instance_rebalance"]
  to   = module.karpenter["current"].aws_cloudwatch_event_rule.this["instance_rebalance"]
}

moved {
  from = module.karpenter["legacy"].aws_cloudwatch_event_target.this["instance_rebalance"]
  to   = module.karpenter["current"].aws_cloudwatch_event_target.this["instance_rebalance"]
}

moved {
  from = module.karpenter["legacy"].aws_cloudwatch_event_rule.this["instance_state_change"]
  to   = module.karpenter["current"].aws_cloudwatch_event_rule.this["instance_state_change"]
}

moved {
  from = module.karpenter["legacy"].aws_cloudwatch_event_target.this["instance_state_change"]
  to   = module.karpenter["current"].aws_cloudwatch_event_target.this["instance_state_change"]
}

moved {
  from = module.karpenter["legacy"].aws_cloudwatch_event_rule.this["capacity_reservation_interruption"]
  to   = module.karpenter["current"].aws_cloudwatch_event_rule.this["capacity_reservation_interruption"]
}

moved {
  from = module.karpenter["legacy"].aws_cloudwatch_event_target.this["capacity_reservation_interruption"]
  to   = module.karpenter["current"].aws_cloudwatch_event_target.this["capacity_reservation_interruption"]
}
