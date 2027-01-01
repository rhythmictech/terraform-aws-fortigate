terraform {
  required_version = ">= 0.13.4"

  required_providers {
    aws = {
      source = "hashicorp/aws"
      # 6.0 removed the `vpc` argument of aws_eip, which this release still uses.
      version = ">= 3.8, < 6.0"
    }
  }
}
