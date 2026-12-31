terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source = "hashicorp/aws"
      # 6.10 added primary_network_interface on aws_instance.
      version = ">= 6.10"
    }
  }
}
