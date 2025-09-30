# Terragrunt with Local State Files

## Overview

This Terragrunt configuration uses **local state files** instead of remote S3 state, allowing you to:

- ✅ **Keep existing Terraform state files**
- ✅ **Use Terragrunt's DRY features**
- ✅ **Maintain same state file approach**
- ✅ **No additional AWS resources needed**

## State File Structure

```
terragrunt-infrastructure/
└── environments/
    ├── dev/
    │   ├── vpc/
    │   │   └── terraform.tfstate          # VPC state
    │   └── flexible-elb-cluster/
    │       └── terraform.tfstate          # EKS + NLB state
    ├── staging/
    │   └── ...                            # Staging states
    └── prod/
        └── ...                            # Production states
```

## Migration from Existing Terraform

### Option 1: Copy Existing State (Recommended)

```bash
# Your current state file
/Users/rupindersingh/terraform_modules/vpc@0.0.1/examples/flexible-elb-cluster/terraform.tfstate

# Copy to Terragrunt location
cp vpc@0.0.1/examples/flexible-elb-cluster/terraform.tfstate \
   terragrunt-infrastructure/environments/dev/flexible-elb-cluster/terraform.tfstate

# Initialize Terragrunt
cd terragrunt-infrastructure/environments/dev/flexible-elb-cluster
terragrunt init
```

### Option 2: Use Migration Script

```bash
cd terragrunt-infrastructure
./migrate-to-terragrunt.sh full-migration
```

### Option 3: Import Existing Resources

```bash
# If you want to start fresh but keep existing resources
cd terragrunt-infrastructure/environments/dev/flexible-elb-cluster

# Import your existing resources
terragrunt import module.eks.module.eks.aws_eks_cluster.this[0] flexible-elb-cluster
terragrunt import aws_lb.main_nlb[0] your-existing-nlb-arn
# ... import other resources
```

## Using Terragrunt with Local State

### Basic Operations

```bash
cd terragrunt-infrastructure/environments/dev/flexible-elb-cluster

# Standard Terraform commands work
terragrunt plan
terragrunt apply
terragrunt destroy
terragrunt output

# State management
terragrunt state list
terragrunt state show resource_name
```

### Multi-Module Operations

```bash
cd terragrunt-infrastructure/environments/dev

# Deploy all modules
terragrunt run-all apply

# Plan all modules
terragrunt run-all plan

# Destroy all modules (in reverse dependency order)
terragrunt run-all destroy
```

### Your NLB Migration Workflow

```bash
cd terragrunt-infrastructure/environments/dev/flexible-elb-cluster

# 1. Deploy with NLB testing enabled
terragrunt apply \
  -var="create_nlb=true" \
  -var="enable_nlb_testing=true" \
  -var="migration_active_target=ipv4" \
  -var="migration_tls_mode=nlb"

# 2. Test NLB setup
./test-nlb-setup.sh full-test

# 3. Enable IPv6 cluster
terragrunt apply -var="enable_ipv6=true"

# 4. Test IPv6 on alternative port
curl -k -H "Host: xyz.local" "https://$(terragrunt output -raw nlb_dns_name):8443"

# 5. Migrate traffic to IPv6 + ingress TLS
terragrunt apply \
  -var="migration_active_target=ipv6" \
  -var="migration_tls_mode=ingress"

# 6. Validate migration
curl -k -H "Host: xyz.local" "https://$(terragrunt output -raw nlb_dns_name):443"
```

## Benefits of This Approach

### ✅ **Keeps Your Existing Workflow**

- Same local state files
- No S3 bucket setup required
- No DynamoDB table needed
- No additional AWS costs

### ✅ **Adds Terragrunt Benefits**

- DRY configuration
- Environment management
- Dependency management
- Consistent provider setup

### ✅ **Easy Migration**

- Copy existing state files
- No complex state migration
- Immediate Terragrunt benefits
- Rollback to plain Terraform anytime

## State File Management

### Backup Strategy

```bash
# Automatic backups (Terragrunt creates .backup files)
ls environments/dev/flexible-elb-cluster/
# terraform.tfstate
# terraform.tfstate.backup

# Manual backups
cp terraform.tfstate terraform.tfstate.manual.$(date +%Y%m%d_%H%M%S)
```

### State Sharing Between Environments

```bash
# Copy dev state to staging (if needed)
cp environments/dev/flexible-elb-cluster/terraform.tfstate \
   environments/staging/flexible-elb-cluster/terraform.tfstate

# Modify for staging environment
cd environments/staging/flexible-elb-cluster
terragrunt apply -var="environment=staging"
```

### Version Control

```bash
# Add to .gitignore (recommended)
echo "*.tfstate*" >> .gitignore
echo "*.terraform*" >> .gitignore

# Or commit state files (if team needs shared state)
git add environments/*/terraform.tfstate
git commit -m "Add Terragrunt state files"
```

## Troubleshooting

### State File Issues

```bash
# If state gets corrupted
terragrunt init -reconfigure

# Force unlock if locked
terragrunt force-unlock LOCK_ID

# Refresh state
terragrunt refresh
```

### Module Path Issues

```bash
# Show effective configuration
terragrunt show-config

# Debug module resolution
terragrunt apply --terragrunt-log-level debug
```

## Converting Back to Plain Terraform

If you ever want to go back to plain Terraform:

```bash
# Copy state file back
cp terragrunt-infrastructure/environments/dev/flexible-elb-cluster/terraform.tfstate \
   vpc@0.0.1/examples/flexible-elb-cluster/terraform.tfstate

# Use regular Terraform
cd vpc@0.0.1/examples/flexible-elb-cluster
terraform init
terraform plan
```

## Summary

This setup gives you:

- 🎯 **Same state file approach** as requested
- 🚀 **Terragrunt DRY benefits** without complexity
- 🔄 **Easy migration** from existing Terraform
- 🛡️ **Zero-downtime NLB migration** capabilities
- 📊 **Multi-environment support** ready when needed

**Your existing state files work perfectly with Terragrunt!** 🎉
