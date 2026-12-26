# ICA0024 Lab 4: Group 3

A small web service on AWS, built by four people in one repository. The
infrastructure is split into parts, each with its own folder, owner and
GitHub Actions pipeline. The parts build on each other, so a change in one part
can need a change in another.

## Architecture

```mermaid
flowchart LR
    subgraph repo["GitHub repository"]
        net["network/"]
        mod["modules/web-server/<br/>released as v1.0.0"]
        app["app/"]
        mon["monitoring/"]
    end

    subgraph aws["AWS eu-north-1, shared TalTech account"]
        state[("S3 bucket<br/>group3-lab4-tfstate")]
        vpc["VPC 10.0.0.0/16<br/>public subnet, internet gateway"]
        web["EC2 web server<br/>nginx on port 80"]
        cw["CloudWatch<br/>dashboard, alarms"]
    end

    user(("Browser"))

    net -->|network pipeline| vpc
    app -->|app pipeline| web
    mon -->|monitoring pipeline| cw

    mod -.->|"module, pinned to a tag"| app
    net -.->|"vpc_id, public_subnet_ids"| app
    app -.->|"app_url, instance_ids"| mon
    net & app & mon ---|Terraform state| state

    web --- vpc
    cw -->|watches| web
    user -->|HTTP| web
```

The dotted lines are what one part takes from another. Outputs are read from
the other part's Terraform state in S3, and the module is used at a released
git tag, so a module change reaches the app only when the app moves to the new
tag.

## Parts

| Part | What it creates | Owner | Status |
|---|---|---|---|
| [network](network/) | VPC, public subnet, internet gateway, shared state bucket | KarlErikOol | deployed |
| [modules/web-server](modules/web-server/) | Reusable EC2 server with nginx, tested and versioned | karilina | released `v1.0.0` |
| app | The web server, built from the module in our network | _free_ | not started |
| monitoring | CloudWatch dashboard and alarms for the app | mpoldu | in progress |

[TODO.md](TODO.md) has the tasks, who took them, and what is done.

## How we work

```mermaid
flowchart LR
    b["Branch<br/>e.g. network/add-vpc"] --> pr["Pull request<br/>checks and plan"]
    pr --> rev["Review by<br/>another member"]
    rev --> m["Merge to main"]
    m --> d["Pipeline deploys<br/>to AWS"]
```

Nobody deploys from their own computer: merging to `main` is the only way a
change reaches AWS. The rules are in [TODO.md](TODO.md#how-to-work).

## Pipelines

Each part has a workflow in [.github/workflows](.github/workflows) that runs
only when its own folder changes.

| When | Network, app, monitoring | Module |
|---|---|---|
| Pull request | `fmt`, `validate`, `plan` | `fmt`, `validate`, `terraform test` |
| Merge to `main` | `apply` | the same checks |
| New version | | git tag, e.g. `v1.1.0` |

GitHub Actions logs in to AWS without stored keys, through the role
`group3-lab4-github-actions` (see [network/README.md](network/README.md)).

## Clean up

After the presentation, [scripts/destroy.sh](scripts/destroy.sh) removes
monitoring, app and network in that order, then the state bucket.
