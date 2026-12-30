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
      Project   = "group3-lab4"
      Owner     = "group3"
      Part      = "bootstrap"
      ManagedBy = "terraform"
    }
  }
}

data "aws_caller_identity" "current" {}

locals {
  # The TalTech account already has this login provider, and allows only one.
  github_provider_arn = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:oidc-provider/token.actions.githubusercontent.com"

  # GitHub includes the owner and repo IDs in the token subject. To look it up:
  # gh api repos/KarlErikOol/ICA0024-lab4/actions/oidc/customization/sub
  github_subject = "repo:KarlErikOol@230154391/ICA0024-lab4@1491744103"

  # The app and monitoring repos. They have their own role, because the student
  # account can't change the trust policy of a role that already exists.
  other_repo_subjects = [
    "repo:KarlErikOol@230154391/ICA0024-lab4-app@1512953768",
    "repo:KarlErikOol@230154391/ICA0024-lab4-monitoring@1512956650",
  ]
}

# --- Terraform state ---

resource "aws_s3_bucket" "state" {
  #checkov:skip=CKV_AWS_18:access logs would need a second bucket, and only our pipeline uses this one
  #checkov:skip=CKV_AWS_144:a copy in another region is too much for a lab's state
  #checkov:skip=CKV_AWS_145:AWS already encrypts it by default (SSE-S3); a KMS key costs extra
  #checkov:skip=CKV2_AWS_61:old state versions are tiny, and the bucket is deleted after the lab
  #checkov:skip=CKV2_AWS_62:nobody needs to be notified when the state changes
  bucket        = "group3-lab4-tfstate"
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

data "aws_iam_policy_document" "github_trust" {
  #checkov:skip=CKV_AWS_358:checkov doesn't know GitHub's subject format with IDs; the condition below allows only this repo
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity", "sts:TagSession"]

    principals {
      type        = "Federated"
      identifiers = [local.github_provider_arn]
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

# The student account can create roles but not delete them, so after the lab
# scripts/destroy.sh removes its permissions and leaves the empty role behind.
resource "aws_iam_role" "github" {
  name               = "group3-lab4-github-actions"
  assume_role_policy = data.aws_iam_policy_document.github_trust.json
}

data "aws_iam_policy_document" "github" {
  # What the four parts need: VPC, servers, load balancer, dashboard and alarms.
  statement {
    actions   = ["ec2:*", "elasticloadbalancing:*", "cloudwatch:*"]
    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["eu-north-1"]
    }
  }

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

resource "aws_iam_role_policy" "github" {
  name   = "lab4"
  role   = aws_iam_role.github.name
  policy = data.aws_iam_policy_document.github.json
}

# --- The same access for the app and monitoring repos ---

data "aws_iam_policy_document" "other_repos_trust" {
  #checkov:skip=CKV_AWS_358:checkov doesn't know GitHub's subject format with IDs; the condition below allows only the app and monitoring repos
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity", "sts:TagSession"]

    principals {
      type        = "Federated"
      identifiers = [local.github_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    # Only these repos, and only from main (apply) or a pull request (plan).
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values = flatten([
        for repo in local.other_repo_subjects : ["${repo}:ref:refs/heads/main", "${repo}:pull_request"]
      ])
    }
  }
}

resource "aws_iam_role" "other_repos" {
  name               = "group3-lab4-github-actions-repos"
  assume_role_policy = data.aws_iam_policy_document.other_repos_trust.json
}

resource "aws_iam_role_policy" "other_repos" {
  name   = "lab4"
  role   = aws_iam_role.other_repos.name
  policy = data.aws_iam_policy_document.github.json
}

output "role_arn" {
  description = "Save as the AWS_ROLE_ARN variable in this repo."
  value       = aws_iam_role.github.arn
}

output "other_repos_role_arn" {
  description = "Save as the AWS_ROLE_ARN variable in the app and monitoring repos."
  value       = aws_iam_role.other_repos.arn
}
