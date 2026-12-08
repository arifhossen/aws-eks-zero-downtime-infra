output "cluster_name" {
  value = module.eks.cluster_name
}
output "cluster_endpoint" {
  value = module.eks.cluster_endpoint
}
output "cluster_certificate_authority_data" {
  value = module.eks.cluster_certificate_authority_data
}
output "oidc_provider_arn" {
  value = module.eks.oidc_provider_arn
}
output "node_security_group_id" {
  value = module.eks.node_security_group_id
}

# Controller IRSA role ARNs (use in each chart's serviceAccount.annotations)
output "alb_controller_role_arn" {
  value = module.irsa_alb.iam_role_arn
}
output "external_secrets_role_arn" {
  value = module.irsa_external_secrets.iam_role_arn
}
output "karpenter_controller_role_arn" {
  value = module.karpenter.iam_role_arn
}
output "karpenter_node_iam_role_name" {
  value = module.karpenter.node_iam_role_name
}
output "karpenter_queue_name" {
  value = module.karpenter.queue_name
}

output "backend_app_role_arn" {
  value = module.irsa_backend.iam_role_arn
}

output "loki_bucket" { value = aws_s3_bucket.loki.bucket }
output "tempo_bucket" { value = aws_s3_bucket.tempo.bucket }
output "loki_app_role_arn" { value = module.irsa_loki.iam_role_arn }
output "tempo_app_role_arn" { value = module.irsa_tempo.iam_role_arn }

output "canary_analyst_role_arn" {
  value = module.irsa_canary_analyst.iam_role_arn
}
