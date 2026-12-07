module "server_infra" {
  source = "../../modules"

  stage                       = var.stage
  region                      = var.region
  organization                = var.organization
  project_name                = var.project_name
  aws_profile                 = var.aws_profile
  client                      = var.client
  project                     = var.project
  owner                       = var.owner
  cost_center                 = var.cost_center
  managed_by                  = var.managed_by
  schedule                    = var.schedule
  private_subnet_1_cidr       = var.private_subnet_1_cidr
  private_subnet_2_cidr       = var.private_subnet_2_cidr
  availability_zone_1         = var.availability_zone_1
  availability_zone_2         = var.availability_zone_2
  public_route_tbl_cidr_block = var.public_route_tbl_cidr_block
  cidr_block                  = var.cidr_block
  public_subnet_1_cidr        = var.public_subnet_1_cidr
  public_subnet_2_cidr        = var.public_subnet_2_cidr
  route53_zone_id             = var.route53_zone_id
  github_owner                = var.github_owner
  github_token                = var.github_token
  notification_email          = var.notification_email

  # EKS
  cluster_version     = var.cluster_version
  node_instance_types = var.node_instance_types
  node_capacity_type  = var.node_capacity_type
  node_min            = var.node_min
  node_max            = var.node_max
  node_desired        = var.node_desired

  # Backend app (IRSA) extra grants
  cognito_user_pool_id = var.cognito_user_pool_id

  # GitHub OIDC / CI role
  manage_github_oidc   = var.manage_github_oidc
  create_oidc_provider = var.create_oidc_provider
  github_subs          = var.github_subs
  bedrock_github_subs  = var.bedrock_github_subs
}
