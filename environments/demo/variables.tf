variable "stage" {
  description = "Stage poc,dev,prod"
  type        = string
}

variable "organization" {
  description = "Organization name"
  type        = string
}
variable "project_name" {
  description = "Project name"
  type        = string
}

variable "client" {
  description = "Client name used in default tags"
  type        = string
}

variable "project" {
  description = "Project identifier used in default tags"
  type        = string
}

variable "owner" {
  description = "Owner used in default tags"
  type        = string
}

variable "cost_center" {
  description = "Cost center used in default tags"
  type        = string
}

variable "managed_by" {
  description = "Tool managing the resources, used in default tags"
  type        = string
}

variable "schedule" {
  description = "Schedule tag value used in default tags"
  type        = string
}

variable "region" {
  description = "AWS region for deployment"
  type        = string
}

variable "aws_profile" {
  description = "AWS CLI profile to use"
  type        = string
}

variable "cidr_block" {
  description = "VPC CIDR Block"
  type        = string
}

variable "public_subnet_1_cidr" {
  description = "Public subnet 1 CIDR Block"
  type        = string
}

variable "public_subnet_2_cidr" {
  description = "Public subnet 2 CIDR Block"
  type        = string
}

variable "private_subnet_1_cidr" {
  description = "Private subnet 1 CIDR Block"
  type        = string
}

variable "private_subnet_2_cidr" {
  description = "Private subnet 2 CIDR Block"
  type        = string
}

variable "public_route_tbl_cidr_block" {
  description = "Public Route table CIDR Block"
  type        = string
}

variable "availability_zone_1" {
  description = "Availability Zone 1"
  type        = string
}

variable "availability_zone_2" {
  description = "Availability Zone 2"
  type        = string
}

variable "route53_zone_id" {
  description = "AWS Route 53 Zone ID"
  type        = string
}

variable "cognito_user_pool_id" {
  description = "Cognito user pool ID the backend app manages group membership in"
  type        = string
  default     = ""
}

variable "notification_email" {
  description = "Notification email"
  type        = string
}

variable "github_token" {}
variable "github_owner" {}

# ---- EKS ----
variable "cluster_version" {
  description = "EKS Kubernetes version"
  type        = string
}
variable "node_instance_types" {
  description = "EKS managed node group instance types"
  type        = list(string)
}
variable "node_capacity_type" {
  description = "EKS managed node group capacity type: ON_DEMAND or SPOT"
  type        = string
}
variable "node_min" {
  description = "EKS node group min size"
  type        = number
}
variable "node_max" {
  description = "EKS node group max size"
  type        = number
}
variable "node_desired" {
  description = "EKS node group desired size"
  type        = number
}

# ---- GitHub OIDC / CI role ----
variable "manage_github_oidc" {
  type    = bool
  default = false
}
variable "create_oidc_provider" {
  type    = bool
  default = false
}
variable "github_subs" {
  description = "Repos allowed to assume the CI role via GitHub OIDC (repo:OWNER/REPO:* subject claims)"
  type        = list(string)
  default     = []
}

variable "bedrock_github_subs" {
  description = "Repos allowed to assume the Bedrock-only GitHub Actions role (gitops change bot)"
  type        = list(string)
  default     = []
}
