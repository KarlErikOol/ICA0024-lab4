# Lab 4 TODO

Pick a job and write your name next to it. The notes under each task are
examples, so feel free to do it differently.

Never commit AWS keys or `.tfstate` files, the repo is public.

We deploy to the shared TalTech account, so start every AWS name with
`group3-lab4-` and don't touch anything else there.

## How to work

Every change goes through a branch and a pull request (PR), not straight to `main`.
Name the branch after your part and what you do:

```bash
git switch main && git pull
git switch -c network/add-vpc        # your part / what you do
git add network/
git commit -m "feat(network): add VPC"
git push -u origin network/add-vpc   # then open a PR on GitHub
```

Then:

1. Ask someone else to review. The owner of the part you change is asked automatically.
2. Fix what they find, in new commits on the same branch.
3. When they approve, merge with **Create a merge commit** (not squash, so every
   commit stays in the history) and delete the branch.

Only writing your name or ticking a box in this file can go straight to `main`.

## 1. Network (`network/`) - who: KarlErikOol

- [x] S3 bucket for shared Terraform state
  - One bucket for everyone, with a separate key per part, e.g. `network/terraform.tfstate`
- [x] AWS access for GitHub Actions
  - An IAM role through OIDC, or access keys saved in GitHub Secrets
- [x] VPC and public subnet
  - E.g. VPC `10.0.0.0/16`, subnet `10.0.1.0/24`, internet gateway, region `eu-north-1`
  - Outputs for the app: `vpc_id`, `public_subnet_ids`
- [x] Pipeline
  - `.github/workflows/network.yml`: `fmt`, `validate` and `plan` on a PR, `apply` after merge
  - Runs only when `network/` changes, the other parts can copy it

## 2. Web server module (`modules/web-server/`) - who: karilina

- [x] EC2 instance with a simple web page
  - E.g. `t3.micro` that installs nginx in `user_data`, and a security group that opens port 80
  - Inputs: `name`, `vpc_id`, `subnet_id`. Outputs: `instance_id`, `public_ip`
- [x] Terraform test
  - E.g. check that port 80 is open and the instance type is right
- [x] Pipeline
  - `.github/workflows/modules.yml`: `fmt`, `validate` and `terraform test`, no deploy
- [ ] Release tag `v1.0.0`
  - `git tag v1.0.0 && git push origin v1.0.0` on `main`, after the PR is merged

## 3. App (`app/`) - who: _free_

Needs 1 and 2 before it can deploy.

- [ ] Use the network and the web server module
  - Read `vpc_id` and `public_subnet_ids` with `terraform_remote_state`
  - Module source: `git::https://github.com/KarlErikOol/ICA0024-lab4.git//modules/web-server?ref=v1.0.0`
- [ ] Output the app URL
  - E.g. `app_url = "http://<public_ip>"`, and `instance_ids` for monitoring
- [ ] Pipeline
  - `.github/workflows/app.yml`, same steps as network
  - Could also start by itself after the network pipeline (`workflow_run`)

## 4. Monitoring (`monitoring/`) - who: mpoldu

Needs 3 before it can deploy.

- [ ] CloudWatch dashboard and alarms for the app
  - Read `instance_ids` with `terraform_remote_state`
  - E.g. graphs for CPU and network traffic, alarms for CPU over 80% and failed status checks
- [ ] Pipeline
  - `.github/workflows/monitoring.yml`, same steps as network
  - Could also start by itself after the app pipeline

## Together, when all parts work

- [ ] Add a second subnet (1) and run two servers behind a load balancer (3)
  - The subnet must be in another availability zone, e.g. `eu-north-1b`
- [ ] Release module `v1.1.0` (2) and use it in the app (3)
  - E.g. a new input for the page text, then change `?ref=v1.0.0` to `v1.1.0` in `app/`
- [ ] Add a load balancer alarm (4)
  - E.g. alarm when `UnHealthyHostCount` is above 0
- [ ] README with architecture diagram
  - What it is, how to run it, who did what. The diagram can be Mermaid
- [ ] Practise the live demo
  - E.g. change the page text in a PR, merge it and show the pipeline deploy it
- [ ] Destroy everything in AWS afterwards
  - `./scripts/destroy.sh`, see the [network README](network/README.md#clean-up)
