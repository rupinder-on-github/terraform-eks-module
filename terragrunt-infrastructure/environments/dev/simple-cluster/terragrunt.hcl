# environments/dev/simple-cluster/terragrunt.hcl
# Simple Terragrunt configuration for managing existing cluster

# Include root configuration
include "root" {
  path = find_in_parent_folders()
}

# Use local Terraform files
terraform {
  # Use current directory
}

# All inputs organized by category (as requested)
inputs = {
  # ========================================
  # AWS Configuration
  # ========================================
  aws_region = "us-east-2"
  
  # ========================================
  # VPC Inputs
  # ========================================
  vpc_name = "eks-flexible-elb-vpc"
  vpc_cidr = "10.2.0.0/16"
  enable_ipv6 = false
  public_subnet_cidrs = ["10.2.1.0/24", "10.2.2.0/24", "10.2.3.0/24"]
  private_subnet_cidrs = ["10.2.11.0/24", "10.2.12.0/24", "10.2.13.0/24"]
  enable_nat_gateway = true
  single_nat_gateway = true
  enable_flow_logs = false
  flow_logs_retention_days = 7
  
  # ========================================
  # EKS Inputs
  # ========================================
  cluster_name = "flexible-elb-cluster"
  cluster_version = "1.28"
  enable_ipv6 = false
  service_ipv4_cidr = null
  
  # Security Groups
  create_cluster_security_group = true
  create_node_security_group = true
  enable_default_security_group_rules = true
  
  # Access Configuration
  enable_public_access = false
  enable_private_access = true
  public_access_cidrs = []
  
  # IAM Configuration
  create_cluster_iam_role = true
  create_node_iam_resources = true
  
  # Logging
  enable_cluster_logging = true
  cluster_log_types = ["api", "audit"]
  log_retention_days = 7
  
  # Encryption
  enable_encryption = true
  kms_key_deletion_window = 7
  
  # IRSA
  enable_irsa = true
  enable_cluster_creator_admin_permissions = true
  
  # Windows support
  enable_windows_support = false
  
  # ========================================
  # EKS Node Groups
  # ========================================
  eks_managed_node_groups = {
    main_nodes = {
      instance_types = ["t3.small"]
      capacity_type = "ON_DEMAND"
      min_size = 4
      max_size = 4
      desired_size = 4
      ami_type = "BOTTLEROCKET_x86_64"
      disk_size = 20
      use_custom_launch_template = false
      remote_access = {}
    }
  }
  
  # ========================================
  # EKS Addons
  # ========================================
  cluster_addons = {
    coredns = {
      enabled = true
      most_recent = true
    }
    kube-proxy = {
      enabled = true
      most_recent = true
    }
    vpc-cni = {
      enabled = true
      most_recent = true
    }
    aws-ebs-csi-driver = {
      enabled = true
      most_recent = true
    }
  }
  
  # ========================================
  # Bastion Host Inputs
  # ========================================
  bastion_public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQDXB3hc3jBIqt5/+oNhfEXgIXbscbmHhA8yDX1oHGZgD/rGXYFtC4JbWryLq2cX8CEXLxeIKIzeGo8Q5lU2giIqmERxHxi77b2TQ2SY6+yoxQ5zrhATG5aaPX583RgmIbll/5rDxY3RJ5Cm2sL4vUaRUwc0LnJtTxaxfKt4gwpeIrrqoiaMdxs5jQwEFlQYDc6adDLOde1yzFSiIUMEAKpWXsH2GxnVgtNrHmpF75JTkH7hQmADjZXLAk+lEsCm+0mdb+pSzEnJqZ1SC90XGHV+S2v+jGuYDyKHMMaZ1Je2M7wX/rk8L2Pbakl3Kjw4eJYgi+5j3ypfvYyzoK2egy3H rupindersingh@XE-USA-IT-00108"
}

