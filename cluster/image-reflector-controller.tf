module "image_reflector_controller_irsa" {
  source   = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts"
  version  = "6.11.3"
  for_each = var.enable_image_reflector_controller ? local.iam_role_name_prefixes : {}

  name            = "${each.value}flux-image-reflector-controller"
  use_name_prefix = false

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["flux-system:image-reflector-controller"]
    }
  }

  policies = {
    ecr_read = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
  }
}

output "image_reflector_controller_role_arn" {
  description = "IAM role ARN for the Flux image-reflector-controller"
  value       = var.enable_image_reflector_controller ? module.image_reflector_controller_irsa["current"].arn : null
}
