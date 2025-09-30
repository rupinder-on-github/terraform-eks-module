# examples/private-ipv4-cluster/main.tf
# Simple, reliable private IPv4 EKS cluster

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  required_version = ">= 1.0"
}

provider "aws" {
  region = var.aws_region
}

# Data source to get current AWS caller identity
data "aws_caller_identity" "current" {}

# VPC Module - IPv4 only for reliability
module "vpc" {
  source = "../../"

  vpc_name = "eks-private-vpc"
  vpc_cidr = "10.0.0.0/16"

  # IPv4 only - no IPv6 complexity
  enable_ipv6 = false

  # Subnet configuration
  public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  private_subnet_cidrs = ["10.0.11.0/24", "10.0.12.0/24", "10.0.13.0/24"]

  # NAT Gateway configuration
  enable_nat_gateway = true
  single_nat_gateway = true  # Cost optimization - single NAT

  # Optional: Enable VPC Flow Logs
  enable_flow_logs         = false  # Disable for cost savings
  flow_logs_retention_days = 7

  tags = {
    Environment = "test"
    Project     = "eks-private-test"
    ManagedBy   = "terraform"
  }
}

# EKS Module - Private IPv4 cluster
module "eks" {
  source = "../../../eks@0.0.1"

  cluster_name    = "private-ipv4-cluster"
  cluster_version = "1.28"

  # VPC Configuration - Private subnets only
  vpc_id             = module.vpc.vpc_id
  subnet_ids         = module.vpc.private_subnet_ids  # Private subnets only for control plane
  private_subnet_ids = module.vpc.private_subnet_ids  # Private subnets for nodes

  # IPv4 Configuration - No IPv6 complexity
  enable_ipv6       = false
  service_ipv4_cidr = null

  # Security Groups - Simplified (always enable default rules)
  create_cluster_security_group       = true
  create_node_security_group          = true
  enable_default_security_group_rules = true

  # Additional security group rules - Allow bastion access
  cluster_security_group_additional_rules = {
    ingress_bastion_https = {
      description = "HTTPS access from bastion"
      type        = "ingress"
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = ["10.0.0.0/16"]  # Allow from VPC
    }
  }

  # Access Configuration - Private only
  enable_public_access  = false  # No public internet access
  enable_private_access = true   # Private endpoint only
  public_access_cidrs   = []     # No public access

  # IAM Configuration
  create_cluster_iam_role   = true
  create_node_iam_resources = true

  # Logging - Minimal for cost savings
  enable_cluster_logging = true
  cluster_log_types      = ["api", "audit"]  # Reduced logging
  log_retention_days     = 7

  # Encryption
  enable_encryption       = true
  kms_key_deletion_window = 7

  # IRSA
  enable_irsa = true
  enable_cluster_creator_admin_permissions = true

  # Access entries for EKS cluster
  access_entries = {
    cluster_creator = {
      principal_arn = data.aws_caller_identity.current.arn
      policy_associations = {
        admin = {
          policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = {
            type = "cluster"
          }
        }
      }
    }
    bastion_host = {
      principal_arn = aws_iam_role.bastion.arn
      policy_associations = {
        admin = {
          policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = {
            type = "cluster"
          }
        }
      }
    }
  }

  # Node Groups - Updated for AL2023 (future-proof)
  eks_managed_node_groups = {
    private_nodes = {
      instance_types = ["t3.small"]  # Reliable size
      capacity_type  = "ON_DEMAND"
      min_size       = 2
      max_size       = 2
      desired_size   = 2
      ami_type       = "AL2023_x86_64_STANDARD"  # Amazon Linux 2023 - future-proof
      disk_size      = 20

      labels = {
        Environment = "test"
        NodeGroup   = "private-nodes"
        ClusterType = "private"
      }

      # Disable custom launch template to avoid user data issues
      use_custom_launch_template = false

      # Remote access configuration
      remote_access = {}
    }
  }

  # Addons - IPv4 only (simpler)
  cluster_addons = {
    coredns = {
      enabled     = true
      most_recent = true
    }
    kube-proxy = {
      enabled     = true
      most_recent = true
    }
    vpc-cni = {
      enabled     = true
      most_recent = true
      # No IPv6 configuration - keep it simple
    }
    aws-ebs-csi-driver = {
      enabled     = true
      most_recent = true
    }
  }

  # Windows support - disabled
  enable_windows_support = false

  tags = {
    Environment = "test"
    Project     = "eks-private-test"
    ManagedBy   = "terraform"
  }
}
