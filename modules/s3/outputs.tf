# ============================================================================
# S3 and Logs
# ============================================================================

output "artifacts_bucket_name" {
  description = "Name of the S3 bucket for pipeline artifacts"
  value       = aws_s3_bucket.pipeline_artifacts.bucket
}

output "artifacts_bucket_arn" {
  description = "ARN of the S3 bucket for pipeline artifacts"
  value       = aws_s3_bucket.pipeline_artifacts.arn
}

output "sass_lambda_artifacts_bucket_name" {
  description = "Name of the S3 bucket for SaaS Lambda artifacts"
  value       = aws_s3_bucket.sass_lambda_artifacts.bucket
}

output "sass_lambda_artifacts_bucket_arn" {
  description = "ARN of the S3 bucket for SaaS Lambda artifacts"
  value       = aws_s3_bucket.sass_lambda_artifacts.arn
}


