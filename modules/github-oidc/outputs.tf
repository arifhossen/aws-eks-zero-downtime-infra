output "gha_ecr_role_arn" {
  value = aws_iam_role.gha_ecr.arn
}
output "gha_ecr_role_name" {
  value = aws_iam_role.gha_ecr.name
}
output "gha_bedrock_role_arn" {
  value = length(aws_iam_role.gha_bedrock) > 0 ? aws_iam_role.gha_bedrock[0].arn : null
}
