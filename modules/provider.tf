terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.95"
    }

    github = {
      source  = "integrations/github"
      version = "~> 5.0" # or whatever version you're using
    }
  }
}

provider "aws" {
  region  = var.region
  profile = var.aws_profile # Use the aws_profile variable

  default_tags {
    tags = {
      Environment = var.stage
      Project     = "${var.client}-${var.project}"
      Owner       = var.owner
      CostCenter  = var.cost_center
      ManagedBy   = var.managed_by
      Schedule    = var.schedule
    }
  }
}

provider "github" {
  token = var.github_token
  owner = var.github_owner
}

