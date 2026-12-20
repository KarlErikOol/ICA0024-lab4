# Network

A VPC (`10.0.0.0/16`) with one public subnet in `eu-north-1a`, deployed by the
[network pipeline](../.github/workflows/network.yml).

## Use it from another part

```hcl
data "terraform_remote_state" "network" {
  backend = "s3"
  config = {
    bucket = "karool-lab4-tfstate"
    key    = "network/terraform.tfstate"
    region = "eu-north-1"
  }
}

# data.terraform_remote_state.network.outputs.vpc_id
# data.terraform_remote_state.network.outputs.public_subnet_ids[0]
```

For your own part, copy the `backend "s3"` block from [versions.tf](versions.tf)
and change `key`, e.g. to `app/terraform.tfstate`.

## First-time setup

Done once, by one person logged in to the AWS account we use:

```bash
cd network/bootstrap
terraform init
terraform apply
gh variable set AWS_ROLE_ARN --body "$(terraform output -raw role_arn)"
gh workflow run network.yml --ref main -f action=apply
```

The last command needs the pipeline to be on `main` already. Keep the
`terraform.tfstate` file this creates in `network/bootstrap`: it is needed to
delete the bucket and role after the lab, and it is not in git.

## Clean up

Destroy monitoring and app first, then:

```bash
gh workflow run network.yml --ref main -f action=destroy
# when that run has finished:
cd network/bootstrap && terraform destroy
```
