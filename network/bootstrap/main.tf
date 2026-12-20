# Run once by hand, before any pipeline can work: creates the state bucket and
# the role GitHub Actions uses. Its own state stays local, because the bucket
# doesn't exist yet when this runs.

terraform {
  required_version = ">= 1.11.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "eu-north-1"

  default_tags {
    tags = {
      Project   = "lab4"
      Part      = "bootstrap"
      ManagedBy = "terraform"
    }
  }
}

locals {
  # GitHub includes the owner and repo IDs in the token subject. To look it up:
  # gh api repos/KarlErikOol/ICA0024-lab4/actions/oidc/customization/sub
  github_subject = "repo:KarlErikOol@230154391/ICA0024-lab4@1491744103"
}

# --- Terraform state ---

resource "aws_s3_bucket" "state" {
  bucket        = "karool-lab4-tfstate"
  force_destroy = true # so the cleanup after the lab can delete old state versions
}

resource "aws_s3_bucket_versioning" "state" {
  bucket = aws_s3_bucket.state.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_public_access_block" "state" {
  bucket = aws_s3_bucket.state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# --- GitHub Actions access, without stored keys ---

resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

data "aws_iam_policy_document" "github_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    # Only this repo, and only from main (apply) or a pull request (plan).
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values = [
        "${local.github_subject}:ref:refs/heads/main",
        "${local.github_subject}:pull_request",
      ]
    }
  }
}

resource "aws_iam_role" "github" {
  name               = "lab4-github-actions"
  assume_role_policy = data.aws_iam_policy_document.github_trust.json
}

# Covers what all four parts need: VPC, EC2, load balancers and CloudWatch.
resource "aws_iam_role_policy_attachment" "ec2" {
  role       = aws_iam_role.github.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2FullAccess"
}

data "aws_iam_policy_document" "state" {
  statement {
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.state.arn]
  }

  # DeleteObject is for releasing the lock file.
  statement {
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = ["${aws_s3_bucket.state.arn}/*"]
  }
}

resource "aws_iam_role_policy" "state" {
  name   = "terraform-state"
  role   = aws_iam_role.github.id
  policy = data.aws_iam_policy_document.state.json
}

output "role_arn" {
  description = "Save as the AWS_ROLE_ARN variable in the GitHub repo."
  value       = aws_iam_role.github.arn
}
