# Web server module

One EC2 server (Ubuntu 24.04) with nginx, a simple web page and a security group
that opens port 80. Checked by the
[modules pipeline](../../.github/workflows/modules.yml).

## Use it

```hcl
module "web" {
  source = "git::https://github.com/KarlErikOol/ICA0024-lab4.git//modules/web-server?ref=v1.0.0"

  name      = "group3-lab4-web"
  vpc_id    = data.terraform_remote_state.network.outputs.vpc_id
  subnet_id = data.terraform_remote_state.network.outputs.public_subnet_ids[0]
}

# module.web.instance_id
# module.web.public_ip
```

The page is ready a minute or two after `apply`, when nginx is installed.

| Input | Description | Default |
| --- | --- | --- |
| `name` | Name of the server, start it with `group3-lab4-` | required |
| `vpc_id` | VPC for the security group | required |
| `subnet_id` | Public subnet in that VPC | required |
| `instance_type` | EC2 instance type | `t3.micro` |

| Output | Description |
| --- | --- |
| `instance_id` | ID of the server |
| `public_ip` | Public IP address of the server |

Changing the web page replaces the server, so its ID and public IP change too.

## Test

The tests use a fake AWS provider, so they need no AWS login and create nothing:

```bash
cd modules/web-server
terraform init
terraform test
```

## Release

After the PR is merged, tag `main`:

```bash
git switch main && git pull
git tag v1.0.0
git push origin v1.0.0
```

Never move a released tag. For a change, release a new version, e.g. `v1.1.0`.
