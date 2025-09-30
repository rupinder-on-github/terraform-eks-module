# NLB Terragrunt Configuration
# Based on flexible-elb-cluster structure

# Include environment variables
include "env" {
  path = "../env.hcl"
}

# Terraform configuration
terraform {
  source = "../../../../../modules/nlb@1.0.0"
}

# Dependency on VPC
dependency "vpc" {
  config_path = "../vpc"
  
  mock_outputs = {
    vpc_id = "vpc-mock"
    public_subnet_ids = ["subnet-mock1", "subnet-mock2"]
    private_subnet_ids = ["subnet-mock3", "subnet-mock4"]
  }
  
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

# Inputs for NLB module
inputs = {
  name_prefix = "appname-dev"
  vpc_id = dependency.vpc.outputs.vpc_id
  public_subnet_ids = dependency.vpc.outputs.public_subnet_ids
  private_subnet_ids = dependency.vpc.outputs.private_subnet_ids
  create_nlb = true
  import_existing_nlb = false
  existing_nlb_name = ""
  nlb_internal = false
  nlb_enable_deletion_protection = true
  nlb_enable_cross_zone_load_balancing = true
  enable_ipv6 = true
  existing_nodeport = 30443
  health_check_path = "/healthz"
  target_group_deregistration_delay = 300
  migration_active_target = "ipv6"
  enable_canary_testing = true
  enable_migration_testing = true
  alternative_https_port = 8443
  canary_port = 8443
  migration_tls_mode = "nlb"
  ssl_certificate_arn = ""
  ssl_policy = "ELBSecurityPolicy-TLS-1-2-2017-01"
  enable_nlb_testing = true
  tags = {
    Environment = "test"
    Project     = "eks-flexible-elb"
    ManagedBy   = "terragrunt"
  }
}
