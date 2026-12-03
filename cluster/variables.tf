# Don't set defaults in this file; set them in terraform.tfvars so all values are in a single location.

variable "alarm_email_addresses" {
  type        = list(string)
  description = "Email addresses subscribed to the CloudWatch alarms SNS topic (cloudwatch-alarms.tf). Each address must confirm the subscription email SNS sends it before notifications are delivered. Ignored when alarm_topic_arn is set — subscribe on the existing topic instead."
}
variable "alarm_topic_arn" {
  type        = string
  description = "ARN of an existing SNS topic for CloudWatch alarms to publish to (cloudwatch-alarms.tf). Set this when the account already runs a notification topic wired to Slack/PagerDuty, so these alarms land where the team already looks. Empty means this module creates its own topic, plus a customer managed KMS key for it, and subscribes alarm_email_addresses."
}
variable "bucket" {
  type        = string
  description = "Recommended naming scheme is $${project}-$${environment}-tf-state-$${region}"
}
variable "cluster_name" {
  type        = string
  description = "Recommended naming scheme is $${project}-$${environment}"
}
variable "org_name" {
  type        = string
  description = "Organization name, used to prefix globally-unique resource names such as S3 buckets."
}
variable "cluster_version" {
  type = string
}
variable "eks_addon_version_aws-ebs-csi-driver" {
  type = string
}
variable "eks_addon_version_aws-efs-csi-driver" {
  type = string
}
variable "eks_addon_version_coredns" {
  type = string
}
variable "eks_addon_version_eks-node-monitoring-agent" {
  type = string
}
variable "eks_addon_version_eks-pod-identity-agent" {
  type = string
}
variable "eks_addon_version_kube-proxy" {
  type = string
}
variable "eks_addon_version_snapshot-controller" {
  type = string
}
variable "eks_addon_version_vpc-cni" {
  type = string
}
variable "keep_unprefixed_iam_roles" {
  type        = bool
  description = "Keeps the old, unprefixed IAM roles (cert-manager, karpenter-node, ...) alongside the <cluster_name>-prefixed ones, so a cluster created before the roles were prefixed can switch over without downtime (UPGRADING.md, v2). False for every new cluster: the unprefixed names collide between clusters in one AWS account."
}
variable "node_group_generations" {
  type = map(object({
    instance_types = list(string)
  }))
  description = "Generations of EKS managed node groups (main.tf), keyed by a name and generation such as ng-1. Each generation gets one node group per zone, named <key>-<zone> (ng-1-a, ng-1-b, ng-1-c). Changing a generation's instance_types replaces its groups, and EKS terminates a deleted group's nodes regardless of PodDisruptionBudgets, so change instance types by adding the next generation (ng-2) instead: docs/changing-instance-types.md. Never rename or reuse a key, since a group's name comes from it and renaming replaces the group too."

  validation {
    condition     = length(var.node_group_generations) > 0
    error_message = "node_group_generations must keep at least one generation; removing the last one deletes every managed node group."
  }
  validation {
    condition     = alltrue([for generation in keys(var.node_group_generations) : can(regex("^[A-Za-z0-9][A-Za-z0-9_-]{0,19}$", generation))])
    error_message = "node_group_generations keys must be 1-20 letters, digits, hyphens or underscores, starting with a letter or digit (e.g. ng-1). The limit keeps the node IAM role's name prefix, <key>-<zone>-eks-node-group-, within IAM's 38 characters."
  }
}
variable "node_ami_release_version" {
  type        = string
  description = "EKS-optimized AMI release version for the managed node groups (main.tf), e.g. \"1.35.8-20260917\". Pinned so that a new AMI release is a deliberate change instead of a node rotation riding along with an unrelated PR — left unset, the module resolves it to the latest release for cluster_version on every plan. Must be a release of cluster_version's Kubernetes minor; run ./update_node_ami.sh to bump both together."
}
variable "enable_image_reflector_controller" {
  type        = bool
  description = "Enables the Flux image-reflector-controller IAM role for ECR read access."
}
variable "enable_route53" {
  type        = bool
  description = "Enables Route53 as the DNS provider, and installs cert-manager and external-dns with AWS IAM OIDC authentication, so we don't have to manage access keys."
}
variable "enable_flow_logs" {
  type        = bool
  description = "Creates the VPC flow logs S3 bucket and turns on VPC flow logging to it (flow-logs.tf, enable_flow_log in main.tf). Leave on for any cluster in SOC 2 / ISO 27001 scope: flow logs are part of the network monitoring evidence (CC7.2, Annex A 8.15/8.16)."
}
variable "enable_tempo" {
  type        = bool
  description = "Creates the Tempo trace-storage S3 bucket and the tempo IRSA role (tempo.tf). Turn off only together with removing Tempo from fluxcd-template; with it off, the tempo_* outputs are null."
}
variable "enable_harbor" {
  type        = bool
  description = "Creates the Harbor registry S3 bucket and the harbor-registry IRSA role (harbor.tf). Only needed when apps/harbor in fluxcd-template runs on EKS; with it off, the harbor_registry_* outputs are null. Harbor's database bucket is separate: add harbor to local.cnpg_databases in cnpg-backups.tf."
}
variable "enable_harbor_ecr_proxy" {
  type        = bool
  description = "Creates the harbor-core IRSA role (harbor.tf), which lets Harbor's pull-through cache pull from this account's private ECR repositories in var.region. Needs enable_harbor, and the ecr-proxy marker enabled in fluxcd-template. The proxy-cache project is public, so anything that can reach Harbor can pull those images; with it off, harbor_core_role_arn is null."
}
variable "enable_woodpecker_cache" {
  type        = bool
  description = "Creates the Woodpecker CI pipeline cache S3 bucket and the woodpecker-cache IRSA role (woodpecker-cache.tf). Only needed when apps/woodpecker in fluxcd-template runs cache plugin steps; with it off, the woodpecker_cache_* outputs are null."
}
variable "create_route53_zone" {
  type    = bool
  default = true
}
variable "create_cni_ipv6_iam_policy" {
  type        = bool
  description = "Creates the account-level AmazonEKS_CNI_IPv6_Policy IAM policy that the node roles attach (main.tf). Its name is fixed, so only one cluster per AWS account can create it: set true on the first cluster in an account and false on every other. Destroying the cluster that owns it breaks the others, so move ownership first."
}
variable "create_spot_service_linked_role" {
  type        = bool
  description = "Creates the account-level AWSServiceRoleForEC2Spot service-linked role that spot NodePools depend on. Set false if the account already has it (any prior spot use creates it implicitly) or another stack manages it — see cluster/karpenter.tf."
}
variable "cnpg_backup_replication" {
  type        = bool
  description = "Replicates every CNPG database backup bucket to replica_region (cnpg-backups.tf). Off, each bucket carries a VantaNoAlert tag instead; on, region loss is covered and Vanta's backup/replication test passes for real. Dev clusters typically leave this off; prod clusters turn it on."
}
variable "replica_region" {
  type        = string
  description = "Destination region for cross-region S3 replication. Today only the CNPG database backup buckets use it (cnpg-backups.tf, when cnpg_backup_replication is on), but it is deliberately not CNPG-named so future replicated buckets can share it. Pick a region different from region, or the replication protects against nothing. Still required (but unused) when nothing replicates, per this repo's no-defaults variables convention."
}
variable "region" {
  type = string
}
variable "template_major_version" {
  type        = number
  description = "The breaking change of aws-eks-template this cluster is up to: 2 once the steps under v2 in UPGRADING.md are done, and so on. Set in cluster/template-version.auto.tfvars, which only exists in cluster repos."
  # The one default in this file, on purpose. The value can't live in
  # terraform.tfvars with the rest: the template ships that file, so a
  # `git merge` of the template would raise the number in the cluster repo
  # and switch off the check below. quickstart.sh writes
  # template-version.auto.tfvars instead, which the template never contains.
  # A cluster from before v2 has no such file, and the default makes it count
  # as 1, so it gets the error message below rather than "no value for
  # required variable".
  default = 1

  validation {
    condition     = var.template_major_version == 2
    error_message = "This code has breaking change v2 of aws-eks-template in it, but this cluster is on v${var.template_major_version} (cluster/template-version.auto.tfvars; v1 if that file is missing). Applying it as-is could replace or delete resources your cluster depends on. Follow UPGRADING.md, one breaking change at a time."
  }
}
variable "tags_git_repo" {
  type        = string
  description = "All AWS resources will have a tag named GitRepo with this value, so we know which repo created our resources."
}
variable "vpc_cidr" {
  type = string
}
variable "zone_name" {
  type = string
}
