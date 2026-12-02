# The major version of aws-eks-template this cluster is on. The plan fails if
# it differs from the one the code expects. Only change it when UPGRADING.md
# tells you to.
template_major_version = 2

bucket = "project1-dev-tf-state-us-east-2"

# These should be the same as the ones in bootstrap/terraform.tfvars.
cluster_name = "project1-dev"
org_name     = "devopscoop"
region       = "us-east-2"

cluster_version = "1.36"

# Use the update_eks_addons.sh script in this directory to automatically update all EKS addon versions in this file.
eks_addon_version_aws-ebs-csi-driver        = "v1.67.2-eksbuild.1"
eks_addon_version_aws-efs-csi-driver        = "v3.5.3-eksbuild.1"
eks_addon_version_snapshot-controller       = "v8.7.0-eksbuild.2"
eks_addon_version_coredns                   = "v1.14.7-eksbuild.22"
eks_addon_version_eks-node-monitoring-agent = "v1.7.6-eksbuild.1"
eks_addon_version_eks-pod-identity-agent    = "v1.4.1-eksbuild.3"
eks_addon_version_kube-proxy                = "v1.36.0-eksbuild.58"
eks_addon_version_vpc-cni                   = "v1.23.2-eksbuild.8"

# Use the update_node_ami.sh script in this directory to update this to the
# latest EKS-optimized AMI release for cluster_version; it also opens a
# fluxcd-template PR pinning Karpenter's nodes to the same release. Pinned so a
# new AMI release rotates the nodes only when someone asks for it — see the
# comment on ami_release_version in main.tf.
node_ami_release_version = "1.36.5-20261026"

# EKS managed node groups, one per zone per generation, named <key>-<zone>
# (ng-1-a, ng-1-b, ng-1-c). Changing instance_types replaces the groups, so
# add the next generation (ng-2) instead: docs/changing-instance-types.md.
node_group_generations = {
  ng-1 = { instance_types = ["t3a.large"] }
}

enable_image_reflector_controller = true
enable_route53                    = true
create_route53_zone               = true
# S3 buckets (and the IAM roles that use them). Flow logs and Tempo are on by
# default; Harbor's registry bucket and the Woodpecker CI cache are off because
# only clusters that run those apps (apps/harbor, apps/woodpecker in
# fluxcd-template) need them. Turning one off on a cluster that already has the
# bucket destroys it, and the apply fails on a non-empty bucket, so empty the
# bucket first (for the versioned Harbor bucket, every version too).
enable_flow_logs        = true
enable_tempo            = true
enable_harbor           = false
enable_woodpecker_cache = false
# Harbor's pull-through cache for this account's private ECR (the harbor-core
# role in harbor.tf). Needs enable_harbor and the ecr-proxy marker in
# fluxcd-template, and makes every image in the account's ECR (in this region)
# pullable by anything that can reach Harbor.
enable_harbor_ecr_proxy = false
# Only for clusters created before the IAM roles were prefixed with the
# cluster name: set true to keep the old unprefixed roles next to the new
# ones while fluxcd-template switches over, then back to false. The steps are
# in UPGRADING.md, under v2. New clusters leave this false.
keep_unprefixed_iam_roles = false
# Set false if another cluster in this AWS account already created the
# account-level AmazonEKS_CNI_IPv6_Policy; see module.eks in cluster/main.tf.
create_cni_ipv6_iam_policy = true
# Set false if the account already has AWSServiceRoleForEC2Spot (any prior
# spot use creates it implicitly); see cluster/karpenter.tf.
create_spot_service_linked_role = true

# Cross-region replication for the CNPG database backup buckets
# (cnpg-backups.tf). Dev clusters leave this false — the buckets get a
# VantaNoAlert tag instead; prod clusters set true for region-loss
# protection and to satisfy Vanta's backup/replication test. Safe to flip on
# later: S3 only replicates new objects, but barman's recovery window churns
# the bucket contents, so coverage converges within one retention period.
# The replica region must differ from region.
cnpg_backup_replication = false
replica_region          = "us-east-1"

# Email addresses that receive CloudWatch alarm notifications, e.g. high CPU
# on an EKS node (see cloudwatch-alarms.tf). Each address must confirm the
# subscription email SNS sends it before notifications are delivered.
# Ignored when alarm_topic_arn is set.
alarm_email_addresses = []

# Existing SNS topic for the CloudWatch alarms to publish to. Empty means this
# module creates its own topic (and a customer managed KMS key for it). Point
# it at a topic that already reaches the team — one with a chat or paging
# integration on it — and the alarms go somewhere a human will see.
alarm_topic_arn = ""

tags_git_repo = "github.com/devopscoop/project1-dev"
# AWS VPCs require a primary IPv4 CIDR even when using IPv6. The IPv6 CIDR is Amazon-provided.
vpc_cidr  = "10.0.0.0/16"
zone_name = "project1-dev.devops.coop"
