data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

# AWS Load Balancer Controller
module "irsa_alb" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "~> 5.0"

  role_name                              = "${var.organization}-irsa-alb-controller-${var.stage}"
  attach_load_balancer_controller_policy = true

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["kube-system:aws-load-balancer-controller"]
    }
  }
  tags = { Stage = var.stage }
}

# External Secrets Operator — allow both <org>/* and <stage>/<org>/* layouts.
# App secrets actually live under <stage>/<org>/* (e.g. dev/awscd/aws/credentials),
# matching the backend role below; keep <org>/* for any legacy keys.
module "irsa_external_secrets" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "~> 5.0"

  role_name                      = "${var.organization}-irsa-external-secrets-${var.stage}"
  attach_external_secrets_policy = true
  external_secrets_secrets_manager_arns = [
    "arn:aws:secretsmanager:*:${data.aws_caller_identity.current.account_id}:secret:${var.organization}/*",
    "arn:aws:secretsmanager:*:${data.aws_caller_identity.current.account_id}:secret:${var.stage}/${var.organization}/*",
  ]

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["external-secrets:external-secrets"]
    }
  }
  tags = { Stage = var.stage }
}

# Karpenter (controller IRSA + node IAM role + instance profile + interruption queue)
module "karpenter" {
  source  = "terraform-aws-modules/eks/aws//modules/karpenter"
  version = "~> 20.31"

  cluster_name = module.eks.cluster_name

  # Use IRSA (not Pod Identity) to match the rest of the controllers
  enable_irsa                     = true
  irsa_oidc_provider_arn          = module.eks.oidc_provider_arn
  irsa_namespace_service_accounts = ["kube-system:karpenter"]
  create_pod_identity_association = false

  node_iam_role_additional_policies = {
    AmazonSSMManagedInstanceCore = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
  }
  tags = { Stage = var.stage }
}

# Backend app (Django) — reads DB creds from Secrets Manager (<stage>/<org>/aws/credentials) via boto3/IRSA
module "irsa_backend" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "~> 5.0"

  role_name = "${var.organization}-irsa-backend-${var.stage}"

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["${var.organization}-${var.stage}:backend"]
    }
  }
  tags = { Stage = var.stage }
}

resource "aws_iam_role_policy" "backend_secrets" {
  name = "${var.organization}-backend-secrets-${var.stage}"
  role = module.irsa_backend.iam_role_name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
      Resource = "arn:aws:secretsmanager:*:${data.aws_caller_identity.current.account_id}:secret:${var.stage}/${var.organization}/*"
    }]
  })
}

# Backend app manages DNS records in the hosted zone (e.g. <workspace>.awscommunityday.io).
resource "aws_iam_role_policy" "backend_route53" {
  count = var.route53_zone_id != "" ? 1 : 0
  name  = "${var.organization}-backend-route53-${var.stage}"
  role  = module.irsa_backend.iam_role_name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "RecordWrite"
        Effect   = "Allow"
        Action   = ["route53:ChangeResourceRecordSets", "route53:ListResourceRecordSets"]
        Resource = "arn:aws:route53:::hostedzone/${var.route53_zone_id}"
      },
      {
        Sid      = "ChangeStatus"
        Effect   = "Allow"
        Action   = ["route53:GetChange"]
        Resource = "arn:aws:route53:::change/*"
      },
    ]
  })
}

# Backend app manages Cognito group membership for workspace users.
resource "aws_iam_role_policy" "backend_cognito" {
  count = var.cognito_user_pool_id != "" ? 1 : 0
  name  = "${var.organization}-backend-cognito-${var.stage}"
  role  = module.irsa_backend.iam_role_name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "cognito-idp:AdminAddUserToGroup",
        "cognito-idp:AdminRemoveUserFromGroup",
        "cognito-idp:AdminGetUser",
      ]
      Resource = "arn:aws:cognito-idp:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:userpool/${var.cognito_user_pool_id}"
    }]
  })
}

# AI canary analyst (Argo Rollouts analysis Job in <org>-<stage>, SA canary-analyst).
# Calls Claude on Amazon Bedrock to explain each canary step.
# Used by gitops repo apps/frontend/components/ai-canary (role awscd-irsa-canary-analyst-demo).
# Invoke Claude on Bedrock. ap-southeast-1 serves Claude Opus 5.5 through the Global
# cross-region inference profile on bedrock-runtime, which needs InvokeModel on the
# profile AND on the foundation model in every region it routes to (global FM ARNs
# have an empty region). bedrock-mantle is kept for regions that serve the model there.
locals {
  claude_bedrock_statements = [
    {
      Sid    = "InvokeClaudeViaInferenceProfiles"
      Effect = "Allow"
      Action = ["bedrock:InvokeModel", "bedrock:InvokeModelWithResponseStream"]
      Resource = [
        "arn:aws:bedrock:*:${data.aws_caller_identity.current.account_id}:inference-profile/global.anthropic.claude-*",
        "arn:aws:bedrock:*::foundation-model/anthropic.claude-*",
        "arn:aws:bedrock:::foundation-model/anthropic.claude-*",
      ]
    },
    {
      Sid      = "ClaudeInAmazonBedrockMantle"
      Effect   = "Allow"
      Action   = ["bedrock-mantle:CreateInference"]
      Resource = "*"
    },
  ]
}

module "irsa_canary_analyst" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "~> 5.0"

  role_name = "${var.organization}-irsa-canary-analyst-${var.stage}"

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["${var.organization}-${var.stage}:canary-analyst"]
    }
  }
  tags = { Stage = var.stage }
}

resource "aws_iam_role_policy" "canary_analyst_bedrock" {
  name = "${var.organization}-canary-analyst-bedrock-${var.stage}"
  role = module.irsa_canary_analyst.iam_role_name
  policy = jsonencode({
    Version   = "2012-10-17"
    Statement = local.claude_bedrock_statements
  })
}
