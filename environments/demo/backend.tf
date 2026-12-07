terraform {
  backend "s3" {
    bucket         = "infra-automation-awscd-ap-southeast-1"
    key            = "awscd_eks/demo/terraform.tfstate"
    region         = "ap-southeast-1"
    dynamodb_table = "terraform-locks"
    encrypt        = true
    profile        = "developersandbox"

  }
}
