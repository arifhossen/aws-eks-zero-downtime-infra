# ──────────────────────────────────────────────────────────────────────────
# Observability storage: S3 buckets + IRSA roles for Loki (logs) and Tempo (traces)
# Bucket names are globally unique; adjust if AWS reports a collision.
# IRSA naming convention: <org>-irsa-<component>-<stage>
# SA subjects live in the monitoring namespace: monitoring-<stage>:loki / :tempo
# ──────────────────────────────────────────────────────────────────────────
locals {
  loki_bucket  = "${var.organization}-loki-${var.stage}"
  tempo_bucket = "${var.organization}-tempo-${var.stage}"
}

resource "aws_s3_bucket" "loki" {
  bucket = local.loki_bucket
  tags = {
    Stage   = var.stage
    Purpose = "loki-logs"
  }
}

resource "aws_s3_bucket" "tempo" {
  bucket = local.tempo_bucket
  tags = {
    Stage   = var.stage
    Purpose = "tempo-traces"
  }
}

resource "aws_s3_bucket_public_access_block" "loki" {
  bucket                  = aws_s3_bucket.loki.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_public_access_block" "tempo" {
  bucket                  = aws_s3_bucket.tempo.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "loki" {
  bucket = aws_s3_bucket.loki.id
  rule {
    id     = "expire"
    status = "Enabled"
    filter {}
    expiration {
      days = 30
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "tempo" {
  bucket = aws_s3_bucket.tempo.id
  rule {
    id     = "expire"
    status = "Enabled"
    filter {}
    expiration {
      days = 14
    }
  }
}

module "irsa_loki" {
  source    = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version   = "~> 5.0"
  role_name = "${var.organization}-irsa-loki-${var.stage}"

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["monitoring-${var.stage}:loki"]
    }
  }
  tags = {
    Stage = var.stage
  }
}

resource "aws_iam_role_policy" "loki_s3" {
  name = "${var.organization}-irsa-loki-${var.stage}-s3"
  role = module.irsa_loki.iam_role_name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["s3:ListBucket", "s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
      Resource = [aws_s3_bucket.loki.arn, "${aws_s3_bucket.loki.arn}/*"]
    }]
  })
}

module "irsa_tempo" {
  source    = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version   = "~> 5.0"
  role_name = "${var.organization}-irsa-tempo-${var.stage}"

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["monitoring-${var.stage}:tempo"]
    }
  }
  tags = {
    Stage = var.stage
  }
}

resource "aws_iam_role_policy" "tempo_s3" {
  name = "${var.organization}-irsa-tempo-${var.stage}-s3"
  role = module.irsa_tempo.iam_role_name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["s3:ListBucket", "s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
      Resource = [aws_s3_bucket.tempo.arn, "${aws_s3_bucket.tempo.arn}/*"]
    }]
  })
}

# Grafana — CloudWatch datasource via IRSA. Grafana uses authType=default (the pod
# credential chain), so the SA annotation eks.amazonaws.com/role-arn must resolve to
# this role or AssumeRoleWithWebIdentity fails and CloudWatch queries error out.
# SA subject: monitoring-<stage>:monitoring-kube-prometheus-stack-grafana
# (kube-prometheus-stack names the Grafana SA <release>-grafana).
module "irsa_grafana" {
  source    = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version   = "~> 5.0"
  role_name = "${var.organization}-irsa-grafana-${var.stage}"

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["monitoring-${var.stage}:monitoring-kube-prometheus-stack-grafana"]
    }
  }
  tags = {
    Stage = var.stage
  }
}

# CloudWatch metrics + Logs Insights read access for the Grafana datasource.
# These read/query actions do not support resource-level scoping, so Resource = "*".
resource "aws_iam_role_policy" "grafana_cloudwatch" {
  name = "${var.organization}-irsa-grafana-${var.stage}-cloudwatch"
  role = module.irsa_grafana.iam_role_name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "cloudwatch:ListMetrics",
        "cloudwatch:GetMetricData",
        "cloudwatch:GetMetricStatistics",
        "cloudwatch:DescribeAlarms",
        "cloudwatch:DescribeAlarmsForMetric",
        "cloudwatch:DescribeAlarmHistory",
        "cloudwatch:GetInsightRuleReport",
        "logs:DescribeLogGroups",
        "logs:GetLogGroupFields",
        "logs:StartQuery",
        "logs:StopQuery",
        "logs:GetQueryResults",
        "logs:GetLogEvents",
        "ec2:DescribeTags",
        "ec2:DescribeInstances",
        "ec2:DescribeRegions",
        "tag:GetResources",
      ]
      Resource = "*"
    }]
  })
}
