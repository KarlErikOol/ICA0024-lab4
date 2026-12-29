# Used for network/ and network/bootstrap/. Run `tflint --init` once.

plugin "terraform" {
  enabled = true
  preset  = "recommended"
}

# AWS rules that `terraform validate` can't know, e.g. invalid instance types.
plugin "aws" {
  enabled = true
  version = "0.50.0"
  source  = "github.com/terraform-linters/tflint-ruleset-aws"
}
