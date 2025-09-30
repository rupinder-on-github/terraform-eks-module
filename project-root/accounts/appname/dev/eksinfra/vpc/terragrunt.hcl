# VPC Terragrunt Configuration
# Based on flexible-elb-cluster structure

# Include environment variables
include "env" {
  path = "../env.hcl"
}

# Terraform configuration
terraform {
  source = "../../../../../modules/vpc@1.0.0"
}

# Inputs for VPC module
inputs = {
  vpc_name = "eks-flexible-elb-vpc-ipv6"
  vpc_cidr = "10.2.0.0/16"
  public_subnet_cidrs  = ["10.2.1.0/24", "10.2.2.0/24", "10.2.3.0/24"]
  private_subnet_cidrs = ["10.2.11.0/24", "10.2.12.0/24", "10.2.13.0/24"]
  enable_nat_gateway = true
  single_nat_gateway = true
  enable_flow_logs = false
  flow_logs_retention_days = 7
  
  # IPv6 Configuration
  enable_ipv6 = true
  
  tags = {
    Environment = "test"
    Project     = "eks-flexible-elb-ipv6"
    ManagedBy   = "terragrunt"
  }
}

# Generate locals from environment variables
locals {
  project_name = "appname"
  environment  = "dev"
}
