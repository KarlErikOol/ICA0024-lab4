# Network

A VPC (`10.0.0.0/16`) with one public subnet in `eu-north-1a`, deployed by the
[network pipeline](../.github/workflows/network.yml).

## Use it from another part

```hcl
data "terraform_remote_state" "network" {
  backend = "s3"
  config = {
    bucket = "group3-lab4-tfstate"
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

Done once, by one person, in the shared TalTech account:

```bash
export AWS_PROFILE=taltech   # your own SSO profile name
aws sso login
cd network/bootstrap
terraform init
terraform apply
gh variable set AWS_ROLE_ARN --body "$(terraform output -raw role_arn)"
for repo in ICA0024-lab4-app ICA0024-lab4-monitoring; do
  gh variable set AWS_ROLE_ARN -R "KarlErikOol/$repo" --body "$(terraform output -raw other_repos_role_arn)"
done
gh workflow run network.yml --ref main -f action=apply
```

The last command needs the pipeline to be on `main` already. Keep the
`terraform.tfstate` file this creates in `network/bootstrap`: `destroy.sh` needs
it, and it is not in git.

## Clean up

[`scripts/destroy.sh`](../scripts/destroy.sh) destroys all parts in the right
order, then the state bucket and the pipeline's permissions. Run it from an
up-to-date `main`, on the computer that did the first-time setup:

```bash
export AWS_PROFILE=taltech && aws sso login
./scripts/destroy.sh
```

App and monitoring are destroyed from their own repos, so clone
[ICA0024-lab4-app](https://github.com/KarlErikOol/ICA0024-lab4-app) and
[ICA0024-lab4-monitoring](https://github.com/KarlErikOol/ICA0024-lab4-monitoring)
next to this repo first.

The roles `group3-lab4-github-actions` and `group3-lab4-github-actions-repos`
stay, without permissions, because the student account can't delete roles.
