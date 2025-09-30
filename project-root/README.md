# Terraform + Terragrunt AWS EKS Project

# Based on flexible-elb-cluster structure

This project provides a production-ready, reusable Terraform + Terragrunt setup for AWS EKS with flexible load balancer support, including both ALB and NLB configurations for zero-downtime migrations.

## Project Structure

```
project-root/
├── modules/
│   ├── vpc@1.0.0/          # Terraform module for VPC
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── eks@1.0.0/          # Terraform module for EKS cluster
│   │   ├── main.tf
│   │   ├── iam.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── bastion@1.0.0/      # Terraform module for bastion host
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── alb@1.0.0/          # Terraform module for Application Load Balancer
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   └── nlb@1.0.0/          # Terraform module for Network Load Balancer
│       ├── main.tf
│       ├── variables.tf
│       └── outputs.tf
│
└── accounts/
    └── appname/
        └── dev/
            └── eksinfra/
                ├── env.hcl              # Common variables for this environment
                ├── vpc/
                │   └── terragrunt.hcl   # Uses vpc@1.0.0 module
                ├── eks/
                │   └── terragrunt.hcl   # Uses eks@1.0.0 module
                ├── bastion/
                │   └── terragrunt.hcl   # Uses bastion@1.0.0 module
                ├── alb/
                │   └── terragrunt.hcl   # Uses alb@1.0.0 module
                └── nlb/
                    └── terragrunt.hcl   # Uses nlb@1.0.0 module
```

## Features

### VPC Module (`vpc@1.0.0`)

- Creates VPC with configurable CIDR block
- Public and private subnets across multiple AZs
- Internet Gateway and NAT Gateways
- Route tables and associations
- Security groups for EKS cluster and nodes
- Configurable availability zones count

### EKS Module (`eks@1.0.0`)

- EKS cluster with configurable Kubernetes version
- Managed node groups with auto-scaling
- Optional Fargate profiles
- IAM roles and policies
- CloudWatch logging
- EKS add-ons support
- Configurable endpoint access

### Terragrunt Configuration

- Environment-specific configuration in `env.hcl`
- Proper dependency management between VPC and EKS
- Local state management (configurable for S3/remote state)
- Reusable across multiple environments

## Usage

### Prerequisites

- Terraform >= 1.0
- Terragrunt >= 0.50
- AWS CLI configured
- kubectl (for cluster access)

### Deploy Infrastructure

1. **Deploy VPC first:**

   ```bash
   cd accounts/appname/dev/eksinfra/vpc
   terragrunt plan
   terragrunt apply
   ```

2. **Deploy EKS cluster:**

   ```bash
   cd ../eks
   terragrunt plan
   terragrunt apply
   ```

3. **Deploy both at once:**
   ```bash
   cd accounts/appname/dev/eksinfra
   terragrunt run-all plan
   terragrunt run-all apply
   ```

### Configure kubectl

After EKS cluster is created, configure kubectl:

```bash
aws eks update-kubeconfig --region us-east-2 --name appname-dev-eks
```

### Customization

#### Environment Variables (`env.hcl`)

Edit `accounts/appname/dev/eksinfra/env.hcl` to customize:

- AWS region
- VPC CIDR block
- EKS cluster name and version
- Node group configuration
- Security settings

#### Module Configuration

- VPC module: Edit `modules/vpc@1.0.0/`
- EKS module: Edit `modules/eks@1.0.0/`

### Adding New Environments

1. Copy the `dev` folder structure
2. Update `env.hcl` with environment-specific values
3. Deploy using the same Terragrunt commands

### Remote State (Optional)

To use S3 for remote state, update `terragrunt.hcl`:

```hcl
remote_state {
  backend = "s3"
  config = {
    bucket         = "your-terraform-state-bucket"
    key            = "${path_relative_to_include()}/terraform.tfstate"
    region         = "us-east-2"
    encrypt        = true
    dynamodb_table = "terraform-locks"
  }
}
```

## Module Dependencies

- EKS module depends on VPC module outputs
- Terragrunt handles dependency resolution automatically
- VPC must be deployed before EKS

## Security Features

- Private subnets for worker nodes
- Security groups with least privilege
- IAM roles with minimal required permissions
- Optional private API endpoint
- Configurable public access CIDRs

## Monitoring and Logging

- CloudWatch log groups for EKS cluster
- Configurable log retention
- EKS control plane logs

## Cost Optimization

- On-demand and spot instance support
- Auto-scaling node groups
- Optional Fargate for serverless workloads
- Configurable instance types

## Cleanup

To destroy all resources:

```bash
cd accounts/appname/dev/eksinfra
terragrunt run-all destroy
```

## Support

This project follows Terraform and Terragrunt best practices:

- DRY (Don't Repeat Yourself) principles
- Environment-specific configurations
- Proper module dependencies
- Production-ready security settings
