terraform {
  backend "s3" {
    bucket         = "infra-automation-awscd-us-east-1"
    key            = "awscd_eks/demo/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "terraform-locks"
    encrypt        = true
    profile        = "developersandbox"

  }
}
