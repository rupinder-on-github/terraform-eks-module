# terragrunt.hcl
# Root Terragrunt configuration for EKS infrastructure

# Configure Terragrunt to automatically retry on known errors
retryable_errors = [
  "(?s).*Error installing provider.*tcp.*connection reset by peer.*",
  "(?s).*ssh_exchange_identification.*Connection closed by remote host.*",
  "(?s).*Client\\.Timeout exceeded while awaiting headers.*",
  "(?s).*connection reset by peer.*",
  "(?s).*TLS handshake timeout.*",
]

# Configure local state backend (uses existing Terraform state files)
remote_state {
  backend = "local"
  
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
  
  config = {
    path = "${get_terragrunt_dir()}/terraform.tfstate"
  }
}

# Skip provider generation - let modules handle their own providers
# This avoids conflicts with existing module provider configurations

# Local values for common configuration
locals {
  # Parse environment and region from path
  environment_vars = read_terragrunt_config(find_in_parent_folders("environment.hcl"))
  region_vars      = read_terragrunt_config(find_in_parent_folders("region.hcl", "environment.hcl"))
  
  # Common values
  aws_region     = local.region_vars.locals.aws_region
  environment    = local.environment_vars.locals.environment
  project_name   = "eks-infrastructure"
  
  # Common tags
  common_tags = {
    Environment = local.environment
    Project     = local.project_name
    ManagedBy   = "terragrunt"
    Region      = local.aws_region
  }
}

# Input variables that will be passed to all child configurations
inputs = {
  aws_region   = local.aws_region
  environment  = local.environment
  project_name = local.project_name
  owner        = "rupindersingh"
  cost_center  = "engineering"
  
  # Common tags
  common_tags = local.common_tags
}

# Terraform configuration
terraform {
  # Automatically find and include all .tf files
  extra_arguments "common_vars" {
    commands = ["plan", "apply", "destroy"]
  }
  
  # Automatically format Terraform files
  before_hook "terraform_fmt" {
    commands = ["plan", "apply"]
    execute  = ["terraform", "fmt", "-recursive"]
  }
  
  # Validate Terraform files
  before_hook "terraform_validate" {
    commands = ["plan", "apply"]
    execute  = ["terraform", "validate"]
  }
}
