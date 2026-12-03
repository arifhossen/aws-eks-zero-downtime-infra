# S3 bucket for CodePipeline artifacts
resource "aws_s3_bucket" "pipeline_artifacts" {
  bucket        = "${var.organization}-${var.project_name}-pipeline-artifacts-${var.stage}"
  force_destroy = var.stage != "prod"

  tags = {
    Name = "${var.organization}-${var.project_name}-pipeline-artifacts-${var.stage}"
  }
}

resource "aws_s3_bucket_versioning" "pipeline_artifacts" {
  bucket = aws_s3_bucket.pipeline_artifacts.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "pipeline_artifacts" {
  bucket = aws_s3_bucket.pipeline_artifacts.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "pipeline_artifacts" {
  bucket = aws_s3_bucket.pipeline_artifacts.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# S3 bucket for SaaS Lambda artifacts
resource "aws_s3_bucket" "sass_lambda_artifacts" {
  bucket        = "${var.organization}-${var.project_name}-sass-lambda-artifacts-${var.stage}"
  force_destroy = var.stage != "prod"

  tags = {
    Name = "${var.organization}-${var.project_name}-sass-lambda-artifacts-${var.stage}"
  }
}

resource "aws_s3_bucket_versioning" "sass_lambda_artifacts" {
  bucket = aws_s3_bucket.sass_lambda_artifacts.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "sass_lambda_artifacts" {
  bucket = aws_s3_bucket.sass_lambda_artifacts.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "sass_lambda_artifacts" {
  bucket = aws_s3_bucket.sass_lambda_artifacts.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

