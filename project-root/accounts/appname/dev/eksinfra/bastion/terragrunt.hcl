# Bastion Terragrunt Configuration
# Based on flexible-elb-cluster structure

# Include environment variables
include "env" {
  path = "../env.hcl"
}

# Terraform configuration
terraform {
  source = "../../../../../modules/bastion@1.0.0"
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

# Inputs for Bastion module
inputs = {
  name_prefix = "appname-dev"
  vpc_id = dependency.vpc.outputs.vpc_id
  subnet_id = dependency.vpc.outputs.public_subnet_ids[0]
  cluster_name = "flexible-elb-cluster-ipv6"
  aws_region = "us-east-2"
  bastion_public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQDXB3hc3jBIqt5/+oNhfEXgIXbscbmHhA8yDX1oHGZgD/rGXYFtC4JbWryLq2cX8CEXLxeIKIzeGo8Q5lU2giIqmERxHxi77b2TQ2SY6+yoxQ5zrhATG5aaPX583RgmIbll/5rDxY3RJ5Cm2sL4vUaRUwc0LnJtTxaxfKt4gwpeIrrqoiaMdxs5jQwEFlQYDc6adDLOde1yzFSiIUMEAKpWXsH2GxnVgtNrHmpF75JTkH7hQmADjZXLAk+lEsCm+0mdb+pSzEnJqZ1SC90XGHV+S2v+jGuYDyKHMMaZ1Je2M7wX/rk8L2Pbakl3Kjw4eJYgi+5j3ypfvYyzoK2egy3H rupindersingh@XE-USA-IT-00108"
  instance_type = "t3.micro"
  tags = {
    Environment = "test"
    Project     = "eks-flexible-elb"
    ManagedBy   = "terragrunt"
  }
}
