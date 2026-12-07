region       = "ap-southeast-1"
stage        = "demo"
aws_profile  = "developersandbox"
organization = "awscd"
project_name = "eks-demo"
client       = "lab"
#Default tags applied to all resources
project     = "awsday"
owner       = "aws-community-team"
cost_center = "awscd-demo-dev-cost"
managed_by  = "terraform"
schedule    = "awscd-dev"

cidr_block = "10.0.0.0/16"
#Public Subnet CIDR Information
public_subnet_1_cidr = "10.0.1.0/24"
public_subnet_2_cidr = "10.0.2.0/24"

#Private Subnet CIDR Information
private_subnet_1_cidr = "10.0.3.0/24"
private_subnet_2_cidr = "10.0.4.0/24"

#Route Table CIDR Information
public_route_tbl_cidr_block = "0.0.0.0/0"

#Availability Zone Information
availability_zone_1 = "ap-southeast-1a"
availability_zone_2 = "ap-southeast-1b"

#Route 53 Zone ID (placeholder)
route53_zone_id = "Z00AWSCDDEMO0000000" # Hosted zone name: awscommunityday.io

#Cognito user pool (backend app manages group membership via IRSA)
cognito_user_pool_id = "ap-southeast-1_AWSCDdemo0"

notification_email = "aws-community-day@example.com"

#GitHub provider credentials (leave empty unless managing GitHub resources)
github_token = ""
github_owner = ""

#EKS Cluster Information
cluster_version     = "1.36"
node_instance_types = ["t3.large"] # 2 vCPU, 8 GiB RAM price : $0.083 per hour
node_capacity_type  = "SPOT"       #  SPOT or ON_DEMAND
node_min            = 1
node_max            = 3
node_desired        = 2

#GitHub Actions OIDC / CI role
manage_github_oidc   = true
create_oidc_provider = true # Create the account-global GitHub OIDC provider (token.actions.githubusercontent.com); it did not pre-exist

#Repos allowed to assume the CI role via GitHub OIDC.
# These repos have GitHub "immutable subject claims" enabled, so the sub carries
# owner-ID/repo-ID (repo:OWNER@<ownerId>/REPO@<repoId>:*) instead of repo:OWNER/REPO:*.
github_subs = [
  "repo:arifhossen@1300242/aws-eks-zero-downtime-frontend@1481702413:*",
  "repo:arifhossen@1300242/aws-eks-zero-downtime-infra@1481714181:*",
]

# GitOps change bot (Bedrock-only role awscd-gha-bedrock-demo), assumed by the gitops
# repo's ai-gitops-change workflow. Both subject formats are listed so it works whether
# or not immutable subject claims are on for that repo.
# Repo ID: gh api repos/arifhossen/aws-eks-zero-downtime-gitops --jq .id
bedrock_github_subs = [
  "repo:arifhossen@1300242/aws-eks-zero-downtime-gitops@GITOPS_REPO_ID:*",
  "repo:arifhossen/aws-eks-zero-downtime-gitops:*",
]
