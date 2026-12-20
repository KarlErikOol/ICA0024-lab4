terraform {
  required_version = ">= 1.11.0" # S3 state locking without DynamoDB

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # Shared by all parts of the lab; each part uses its own key.
  backend "s3" {
    bucket       = "group3-lab4-tfstate"
    key          = "network/terraform.tfstate"
    region       = "eu-north-1"
    use_lockfile = true
  }
}
