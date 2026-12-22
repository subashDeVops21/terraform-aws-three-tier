# AWS Three-Tier Setup with Terraform

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.6-623CE4) ![AWS](https://img.shields.io/badge/AWS-ap--south--1-FF9900)

Terraform modules for a simple three-tier app on AWS: ALB, EC2 Auto Scaling Group and RDS MySQL.
At work I manage AWS infra with Terraform. I built these modules to keep dev and prod the same and stop manual changes in the console.

## Architecture

```mermaid
flowchart TB
  user["Users"] --> r53["Route53 record - optional"]
  r53 --> alb
  subgraph vpc["VPC - 2 AZs"]
    subgraph pub["Public subnets"]
      alb["ALB - HTTP to HTTPS redirect"]
      nat["NAT Gateway"]
    end
    subgraph app["App subnets - private"]
      asg["EC2 Auto Scaling Group - nginx on port 8080"]
    end
    subgraph db["DB subnets - private"]
      rds["RDS MySQL 8.4"]
    end
  end
  alb --> asg
  asg --> rds
  asg --> nat
  rds -.-> secret["Secrets Manager - master password"]
```

## What's inside

```
bootstrap/        # S3 bucket + DynamoDB table for remote state (run once)
envs/dev/         # dev wiring, backend and terraform.tfvars
envs/prod/        # prod wiring, backend and terraform.tfvars
modules/vpc/      # VPC, 3 subnet tiers, IGW, NAT, route tables, optional VPC peering
modules/alb/      # ALB, target group, listeners, optional Route53 alias
modules/asg/      # launch template, ASG, CPU target tracking, IAM role, user_data.sh
modules/rds/      # RDS MySQL, subnet group, parameter group, security group
```

## Key points

- Each env (`envs/dev`, `envs/prod`) only calls the four modules. All the differences live in `terraform.tfvars`.
- Security groups are chained: ALB (80/443 from internet) -> app (8080 from ALB only) -> DB (3306 from app only).
- EC2 uses IMDSv2 only, encrypted gp3 root disk and SSM Session Manager. No SSH keys, no port 22.
- ASG scales on average CPU (target 60%) and does a rolling instance refresh when the launch template changes.
- RDS is private, storage encrypted, master password managed by RDS in Secrets Manager. Slow query log is on (`long_query_time = 2`) and exported to CloudWatch with the error log.
- `deletion_protection` is turned on only when `environment = "prod"`. Prod also keeps a final snapshot.
- All resources get `Project`, `Environment` and `ManagedBy` tags through provider `default_tags`.

| Setting | dev | prod |
|---|---|---|
| VPC CIDR | 10.10.0.0/16 | 10.20.0.0/16 |
| NAT Gateways | 1 (shared) | 1 per AZ |
| EC2 | t3.small, 1-2 | t3.medium, 2-6 |
| RDS | db.t4g.micro, single AZ | db.r7g.large, Multi-AZ |

## How to run

Prerequisites: Terraform >= 1.6, AWS CLI with a profile that can create VPC/EC2/RDS/IAM, and an ACM certificate in ap-south-1.

```bash
# 1. one time: create the state bucket and lock table
cd bootstrap
terraform init && terraform apply

# 2. set certificate_arn (and zone_id / domain_name for prod) in terraform.tfvars
cd ../envs/dev
terraform init
terraform plan -out tfplan
terraform apply tfplan

terraform output alb_dns_name
```

For prod, run the same steps from `envs/prod`. Each env has its own state key in `backend.tf`.

## Problems I faced / Notes

- Two of us ran `apply` on the same env at almost the same time once. After that I moved state to S3 with a DynamoDB lock table. Now the second run just waits for the lock.
- Changing the launch template or security groups used to fail because the old one was still in use. `create_before_destroy` plus `name_prefix` fixed it, and the ASG instance refresh rolls new instances with 50% kept healthy.
- NAT Gateway was a big part of the dev bill. Dev now uses one shared NAT (`single_nat_gateway = true`). Prod keeps one per AZ so one AZ going down does not cut outbound traffic for the other.
- I stopped passing the DB password through tfvars. `manage_master_user_password = true` keeps it out of the state file and the module outputs only the secret ARN.

## Next steps

- dev and prod `main.tf` are the same file copied. I want to move to Terragrunt or a single root with workspaces.
- Wire the VPC peering inputs (`peer_vpc_id`, `peer_vpc_cidr`) from the envs for the shared tools VPC.
- Add a CI pipeline that runs `terraform fmt`, `validate` and `plan` on every pull request.
