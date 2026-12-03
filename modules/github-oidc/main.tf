# GitHub Actions OIDC provider + CI role for pushing to ECR.
# OIDC provider is account-global (one per account): create ONCE from dev, prod sets create_oidc_provider = false.
# The IAM role name is stage-scoped so dev and prod get distinct roles in the same account.
data "aws_caller_identity" "current" {}

locals {
  provider_host = "token.actions.githubusercontent.com"
  provider_arn  = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:oidc-provider/${local.provider_host}"
  role_name     = var.role_name != "" ? var.role_name : "${var.organization}-gha-ecr-${var.stage}"
}

resource "aws_iam_openid_connect_provider" "github" {
  count           = var.create_oidc_provider ? 1 : 0
  url             = "https://${local.provider_host}"
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = ["1c58a3a8518e8759bf075b76b750d4f2df264fcd"]
}

data "aws_iam_policy_document" "trust" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]
    principals {
      type        = "Federated"
      identifiers = [local.provider_arn]
    }
    condition {
      test     = "StringEquals"
      variable = "${local.provider_host}:aud"
      values   = ["sts.amazonaws.com"]
    }
    condition {
      test     = "StringLike"
      variable = "${local.provider_host}:sub"
      values   = var.github_subs
    }
  }
}

resource "aws_iam_role" "gha_ecr" {
  name               = local.role_name
  assume_role_policy = data.aws_iam_policy_document.trust.json
  tags               = { Purpose = "github-actions-ecr", Stage = var.stage }
}

data "aws_iam_policy_document" "ecr" {
  statement {
    sid       = "EcrAuth"
    effect    = "Allow"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }
  statement {
    sid       = "EcrPublicAuth"
    effect    = "Allow"
    actions   = ["ecr-public:GetAuthorizationToken", "sts:GetServiceBearerToken"]
    resources = ["*"]
  }
  statement {
    sid    = "EcrPushPull"
    effect = "Allow"
    actions = [
      "ecr:BatchCheckLayerAvailability", "ecr:InitiateLayerUpload", "ecr:UploadLayerPart",
      "ecr:CompleteLayerUpload", "ecr:PutImage", "ecr:BatchGetImage", "ecr:GetDownloadUrlForLayer"
    ]
    resources = [
      "arn:aws:ecr:us-east-1:${data.aws_caller_identity.current.account_id}:repository/*_eks_ecr_repo_*",
      "arn:aws:ecr:ap-southeast-1:${data.aws_caller_identity.current.account_id}:repository/*_eks_ecr_repo_*",
    ]
  }
}

resource "aws_iam_role_policy" "ecr" {
  name   = "${local.role_name}-ecr-push-pull"
  role   = aws_iam_role.gha_ecr.id
  policy = data.aws_iam_policy_document.ecr.json
}
