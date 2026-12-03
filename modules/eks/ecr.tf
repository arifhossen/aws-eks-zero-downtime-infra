resource "aws_ecr_repository" "backend_eks" {
  name = "backend_eks_ecr_repo_${var.stage}"
  image_scanning_configuration {
    scan_on_push = true
  }
  tags = { Stage = var.stage }
}

resource "aws_ecr_repository" "frontend_eks" {
  name = "frontend_eks_ecr_repo_${var.stage}"
  image_scanning_configuration {
    scan_on_push = true
  }
  tags = { Stage = var.stage }
}

resource "aws_ecr_repository" "super_admin_eks" {
  name = "super_admin_eks_ecr_repo_${var.stage}"
  image_scanning_configuration {
    scan_on_push = true
  }
  tags = { Stage = var.stage }
}

resource "aws_ecr_repository" "frontend_figma_design_eks" {
  name = "frontend_figma_design_eks_ecr_repo_${var.stage}"
  image_scanning_configuration {
    scan_on_push = true
  }
  tags = { Stage = var.stage }
}
