# examples/ipv4-cluster/main.tf
# Example configuration for IPv4 EKS cluster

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

# VPC Module
module "vpc" {
  source = "../../"

  vpc_name = "eks-ipv4-vpc"
  vpc_cidr = "10.0.0.0/16"

  # IPv4 only
  enable_ipv6 = false

  # Subnet configuration using 10.0.0.0/16
  public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  private_subnet_cidrs = ["10.0.11.0/24", "10.0.12.0/24", "10.0.13.0/24"]

  # NAT Gateway configuration
  enable_nat_gateway = true
  single_nat_gateway = false # One NAT per AZ for HA

  # Optional: Enable VPC Flow Logs
  enable_flow_logs           = true
  flow_logs_retention_days   = 7

  tags = {
    Environment = "test"
    Project     = "eks-ipv4-test"
    ManagedBy   = "terraform"
  }
}

# EKS Module
module "eks" {
  source = "../../../eks@0.0.1"

  cluster_name    = "test-ipv4-cluster"
  cluster_version = "1.28"

  # VPC Configuration
  vpc_id             = module.vpc.vpc_id
  subnet_ids         = module.vpc.eks_cluster_subnet_ids
  private_subnet_ids = module.vpc.eks_node_group_subnet_ids

  # IPv4 Configuration
  enable_ipv6 = false

  # Security Groups
  create_cluster_security_group       = true
  create_node_security_group          = true
  enable_default_security_group_rules = true

  # Access Configuration
  enable_public_access  = true
  enable_private_access = false
  public_access_cidrs   = ["0.0.0.0/0"]

  # IAM Configuration
  create_cluster_iam_role   = true
  create_node_iam_resources = true

  # Logging
  enable_cluster_logging = true
  cluster_log_types      = ["api", "audit", "authenticator"]
  log_retention_days     = 7

  # Encryption
  enable_encryption       = true
  kms_key_deletion_window = 7

  # IRSA
  enable_irsa = true
  enable_cluster_creator_admin_permissions = true

  # Node Groups
  eks_managed_node_groups = {
    default = {
      instance_types = ["t3.medium"]
      capacity_type  = "ON_DEMAND"
      min_size       = 1
      max_size       = 3
      desired_size   = 2
      ami_type       = "AL2_x86_64"
      disk_size      = 50

      labels = {
        Environment = "test"
        NodeGroup   = "default"
      }
    }
  }

  # Addons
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
    }
    aws-ebs-csi-driver = {
      enabled     = true
      most_recent = true
    }
  }

  tags = {
    Environment = "test"
    Project     = "eks-ipv4-test"
    ManagedBy   = "terraform"
  }
}
