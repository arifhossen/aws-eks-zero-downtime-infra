resource "aws_ecr_repository" "ecr_repository" {
  name = "${var.organization}-${var.project_name}-${var.stage}-ecr-repository" # Specify the name of your ECR repository


  tags = {
    Environment = "${var.organization}-${var.project_name}-${var.stage}"
  }
}
