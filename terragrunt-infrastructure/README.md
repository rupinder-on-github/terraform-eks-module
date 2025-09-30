# Terragrunt Infrastructure for EKS

This directory contains Terragrunt configurations for managing your EKS infrastructure with **zero-downtime migration** capabilities.

## 🏗️ Directory Structure

```
terragrunt-infrastructure/
├── terragrunt.hcl                    # Root configuration
├── environment.hcl                   # Environment settings
├── region.hcl                       # Region settings  
├── migrate-to-terragrunt.sh          # Migration script
├── README.md                         # This file
└── environments/
    ├── dev/
    │   ├── environment.hcl            # Dev environment config
    │   ├── vpc/
    │   │   └── terragrunt.hcl         # VPC configuration
    │   └── flexible-elb-cluster/
    │       └── terragrunt.hcl         # EKS + NLB configuration
    ├── staging/
    │   └── environment.hcl            # Staging environment config
    └── prod/
        └── environment.hcl            # Production environment config
```

## 🚀 Quick Start

### 1. Install Terragrunt
```bash
# macOS
brew install terragrunt

# Or download from GitHub releases
curl -LO https://github.com/gruntwork-io/terragrunt/releases/latest/download/terragrunt_darwin_arm64
chmod +x terragrunt_darwin_arm64
sudo mv terragrunt_darwin_arm64 /usr/local/bin/terragrunt
```

### 2. Migrate Existing Infrastructure
```bash
cd terragrunt-infrastructure

# Run complete migration
./migrate-to-terragrunt.sh full-migration
```

### 3. Deploy with Terragrunt
```bash
cd environments/dev

# Deploy all modules
terragrunt run-all apply

# Or deploy individually
cd vpc/
terragrunt apply

cd ../flexible-elb-cluster/
terragrunt apply
```

## 🔧 Key Features

### ✅ **DRY Configuration**
- Common settings in root `terragrunt.hcl`
- Environment-specific overrides
- Shared provider configurations
- Automatic backend generation

### ✅ **State Management**
- S3 backend with encryption
- DynamoDB locking
- Automatic state file organization
- Same state file approach as requested

### ✅ **Migration Support**
- Zero-downtime IPv4 → IPv6 migration
- NLB with dual target groups
- TLS termination migration (NLB → Ingress)
- Automated testing and rollback

### ✅ **Multi-Environment**
- Dev, Staging, Production environments
- Environment-specific configurations
- Consistent module usage across environments

## 🎯 **Your Specific Use Case: NLB Migration**

### Current Setup (IPv4 + NLB TLS)
```bash
cd environments/dev/flexible-elb-cluster

# Deploy with IPv4 and NLB TLS termination
terragrunt apply \
  -var="migration_active_target=ipv4" \
  -var="migration_tls_mode=nlb" \
  -var="attach_existing_cluster_nodes=true" \
  -var="existing_cluster_name=your-existing-cluster"
```

### Test Before Migration
```bash
# Enable testing
terragrunt apply -var="enable_nlb_testing=true"

# Run tests
./test-nlb-setup.sh full-test
```

### Zero-Downtime Migration
```bash
# Step 1: Deploy IPv6 cluster (parallel to IPv4)
terragrunt apply -var="enable_ipv6=true"

# Step 2: Test IPv6 on alternative port
curl -k -H "Host: xyz.local" "https://$(terragrunt output -raw nlb_dns_name):8443"

# Step 3: Switch to IPv6 + Ingress TLS
terragrunt apply \
  -var="migration_active_target=ipv6" \
  -var="migration_tls_mode=ingress"

# Step 4: Validate migration
curl -k -H "Host: xyz.local" "https://$(terragrunt output -raw nlb_dns_name):443"
```

### Rollback if Needed
```bash
terragrunt apply \
  -var="migration_active_target=ipv4" \
  -var="migration_tls_mode=nlb"
```

## 📊 **State File Management**

### Same State File Approach
Terragrunt maintains the **same state file structure** you requested:
- Each environment has its own state file
- S3 backend with consistent naming
- DynamoDB locking for safety
- Automatic state organization

### State File Locations
```
S3: eks-infrastructure-terraform-state-us-east-2-ACCOUNT_ID/
├── environments/dev/vpc/terraform.tfstate
├── environments/dev/flexible-elb-cluster/terraform.tfstate
├── environments/staging/vpc/terraform.tfstate
└── environments/prod/vpc/terraform.tfstate
```

## 🔄 **Common Terragrunt Commands**

### Multi-Module Operations
```bash
# Plan all modules in environment
terragrunt run-all plan

# Apply all modules in environment
terragrunt run-all apply

# Destroy all modules in environment (reverse order)
terragrunt run-all destroy
```

### Individual Module Operations
```bash
# Standard Terraform commands work
terragrunt plan
terragrunt apply
terragrunt destroy
terragrunt output
terragrunt state list
```

### Advanced Operations
```bash
# Show effective configuration
terragrunt show-config

# Validate all configurations
terragrunt run-all validate

# Graph dependencies
terragrunt graph-dependencies
```

## 🛡️ **Benefits Over Plain Terraform**

### 1. **DRY Principle**
- No duplicate provider configurations
- Shared backend configuration
- Common variables and tags

### 2. **Better State Management**
- Automatic S3 backend creation
- Consistent state file naming
- Built-in locking and encryption

### 3. **Dependency Management**
- Automatic dependency resolution
- Parallel execution where possible
- Safe destruction order

### 4. **Environment Consistency**
- Same module, different configurations
- Environment-specific overrides
- Consistent tagging and naming

## 🚨 **Migration Considerations**

### From Existing Terraform
1. **Backup First**: Always backup existing state
2. **Test in Dev**: Validate Terragrunt setup in dev environment
3. **Import Resources**: Use `terragrunt import` for existing resources
4. **Gradual Migration**: Migrate one environment at a time

### State File Compatibility
- ✅ **Same Format**: Terragrunt uses standard Terraform state
- ✅ **S3 Backend**: More reliable than local state
- ✅ **Locking**: Prevents concurrent modifications
- ✅ **Versioning**: State history and rollback capability

## 📈 **Recommended Workflow**

### Development
```bash
cd environments/dev/flexible-elb-cluster
terragrunt plan
terragrunt apply
./test-nlb-setup.sh full-test
```

### Staging
```bash
cd environments/staging/flexible-elb-cluster
terragrunt plan
terragrunt apply
# Run integration tests
```

### Production
```bash
cd environments/prod/flexible-elb-cluster
terragrunt plan
# Manual approval process
terragrunt apply
# Monitor and validate
```

## 🔍 **Troubleshooting**

### Common Issues
1. **AWS Credentials**: Ensure AWS CLI is configured
2. **S3 Permissions**: Check bucket creation permissions
3. **DynamoDB**: Verify table creation permissions
4. **Module Paths**: Ensure relative paths are correct

### Debug Commands
```bash
# Show configuration
terragrunt show-config

# Debug mode
terragrunt apply --terragrunt-log-level debug

# Skip dependency checks
terragrunt apply --terragrunt-ignore-dependency-errors
```

## 💡 **Pro Tips**

1. **Use `run-all`**: Deploy multiple modules efficiently
2. **Environment Variables**: Use `.terragrunt-cache` for caching
3. **Module Versioning**: Pin module versions in production
4. **State Locking**: Always use DynamoDB locking
5. **Backup Strategy**: Regular state file backups

Your infrastructure is now **Terragrunt-ready** with the same state file approach and enhanced migration capabilities! 🎉
