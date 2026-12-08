
#VPC Module
module "vpc" {
  source                      = "./vpc"
  cidr_block                  = var.cidr_block
  public_subnet_1_cidr        = var.public_subnet_1_cidr
  public_subnet_2_cidr        = var.public_subnet_2_cidr
  private_subnet_1_cidr       = var.private_subnet_1_cidr
  private_subnet_2_cidr       = var.private_subnet_2_cidr
  public_route_tbl_cidr_block = var.public_route_tbl_cidr_block
  availability_zone_1         = var.availability_zone_1
  availability_zone_2         = var.availability_zone_2
  stage                       = var.stage
  organization                = var.organization
  project_name                = var.project_name
}

# Security Group Module
module "security_group" {
  source       = "./security-group"
  vpc_id       = module.vpc.vpc_id
  stage        = var.stage
  organization = var.organization
  project_name = var.project_name
}

# s3
module "s3" {
  source       = "./s3"
  stage        = var.stage
  organization = var.organization
  project_name = var.project_name
}

# Iam
module "iam" {
  source                = "./iam"
  stage                 = var.stage
  organization          = var.organization
  project_name          = var.project_name
  github_connection_arn = var.github_connection_arn
  notification_email    = var.notification_email
  artifacts_bucket_arn  = module.s3.artifacts_bucket_arn
}

# ECR
module "ecr" {
  source       = "./ecr"
  stage        = var.stage
  organization = var.organization
  project_name = var.project_name
}

#CloudWatch Logs
module "cloudwatch" {
  source             = "./cloudwatch-logs"
  stage              = var.stage
  organization       = var.organization
  project_name       = var.project_name
  log_retention_days = var.log_retention_days
}

# EKS cluster (awscd_eks_cluster_dev / awscd_eks_cluster_prod)
module "eks" {
  source               = "./eks"
  cluster_name         = "${var.organization}_eks_cluster_${var.stage}"
  node_group_name      = "${var.organization}-eks-ngp-${var.stage}"
  launch_template_name = "${var.organization}-eks-lt-${var.stage}"
  cluster_version      = var.cluster_version
  vpc_id               = module.vpc.vpc_id
  private_subnet_ids   = module.vpc.private_subnet_ids
  node_instance_types  = var.node_instance_types
  capacity_type        = var.node_capacity_type
  node_min             = var.node_min
  node_max             = var.node_max
  node_desired         = var.node_desired

  stage                = var.stage
  organization         = var.organization
  route53_zone_id      = var.route53_zone_id
  cognito_user_pool_id = var.cognito_user_pool_id

  cluster_additional_security_group_ids = [module.security_group.eks_cluster_sg_id]
}

# GitHub Actions OIDC provider + awscd-gha-ecr role (account-global; create from dev only)
module "github_oidc" {
  count                = var.manage_github_oidc ? 1 : 0
  source               = "./github-oidc"
  create_oidc_provider = var.create_oidc_provider
  organization         = var.organization
  stage                = var.stage
  github_subs          = var.github_subs
  bedrock_github_subs  = var.bedrock_github_subs
}
