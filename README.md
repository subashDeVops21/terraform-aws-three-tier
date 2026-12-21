# AWS Three-Tier Architecture with Terraform

Reusable Terraform modules that build a highly available three-tier setup on AWS:

```
                Route53
                   │
        ┌──────────▼──────────┐
        │  ALB (public subnets)│
        └──────────┬──────────┘
                   │
     ┌─────────────▼─────────────┐
     │ EC2 Auto Scaling Group     │   private app subnets (2 AZs)
     └─────────────┬─────────────┘
                   │
     ┌─────────────▼─────────────┐
     │ RDS MySQL (Multi-AZ opt.)  │   private DB subnets
     └───────────────────────────┘
   NAT Gateway for outbound traffic from private subnets
```

## Highlights

- **Modules**: `vpc`, `alb`, `asg`, `rds` – each environment just wires them together.
- **Remote state**: S3 backend with DynamoDB state locking and encryption (`bootstrap/` creates the bucket and table).
- **Zero-downtime changes**: launch template and target group use `create_before_destroy`, and the ASG does an instance refresh.
- **Security**: security groups chain ALB → app → DB, RDS is private, storage encrypted, password kept in Secrets Manager.
- **Cost**: dev uses a single NAT Gateway and small instances; prod uses one NAT per AZ.

## Usage

```bash
# one time: create state bucket + lock table
cd bootstrap && terraform init && terraform apply

# environment
cd ../envs/dev
terraform init
terraform plan -out tfplan
terraform apply tfplan
```

## Inputs per environment

See `envs/dev/terraform.tfvars` and `envs/prod/terraform.tfvars`.
