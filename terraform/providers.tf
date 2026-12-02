provider "aws" {
  # Terraform uses the same AWS credential chain as the AWS CLI.
  region = var.aws_region
}
