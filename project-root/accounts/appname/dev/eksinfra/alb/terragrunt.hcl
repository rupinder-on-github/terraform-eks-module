# ALB Terragrunt Configuration
# Based on flexible-elb-cluster structure

# Include environment variables
include "env" {
  path = "../env.hcl"
}

# Terraform configuration
terraform {
  source = "../../../../../modules/alb@1.0.0"
}

# Dependency on VPC
dependency "vpc" {
  config_path = "../vpc"
  
  mock_outputs = {
    vpc_id = "vpc-mock"
    public_subnet_ids = ["subnet-mock1", "subnet-mock2"]
  }
  
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

# Inputs for ALB module
inputs = {
  name_prefix = "appname-dev"
  vpc_id = dependency.vpc.outputs.vpc_id
  subnet_ids = dependency.vpc.outputs.public_subnet_ids
  create_existing_style_alb = true
  existing_nodeport = 30443
  health_check_path = "/healthz"
  enable_deletion_protection = false
  tags = {
    Environment = "test"
    Project     = "eks-flexible-elb"
    ManagedBy   = "terragrunt"
  }
}
