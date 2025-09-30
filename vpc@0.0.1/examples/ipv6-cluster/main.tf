# examples/ipv6-cluster/main.tf
# Example configuration for IPv6 EKS cluster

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


# VPC Module with IPv6
module "vpc" {
  source = "../../"

  vpc_name = "eks-ipv6-vpc"
  vpc_cidr = "10.1.0.0/16"

  # IPv6 enabled
  enable_ipv6 = true

  # Subnet configuration using 10.1.0.0/16
  public_subnet_cidrs  = ["10.1.1.0/24", "10.1.2.0/24", "10.1.3.0/24"]
  private_subnet_cidrs = ["10.1.11.0/24", "10.1.12.0/24", "10.1.13.0/24"]

  # NAT Gateway configuration
  enable_nat_gateway = true
  single_nat_gateway = false # One NAT per AZ for HA

  # Optional: Enable VPC Flow Logs
  enable_flow_logs           = true
  flow_logs_retention_days   = 7

  tags = {
    Environment = "test"
    Project     = "eks-ipv6-test"
    ManagedBy   = "terraform"
    IPv6Enabled = "true"
  }
}

# EKS Module with IPv6
module "eks" {
  source = "../../../eks@0.0.1"

  cluster_name    = "test-ipv6-cluster"
  cluster_version = "1.33"

  # VPC Configuration - Private cluster only
  vpc_id             = module.vpc.vpc_id
  subnet_ids         = module.vpc.private_subnet_ids  # Private subnets only for control plane
  private_subnet_ids = module.vpc.private_subnet_ids  # Private subnets for nodes

  # IPv6 Configuration
  enable_ipv6       = true
  service_ipv6_cidr = null # Let AWS assign automatically

  # Security Groups
  create_cluster_security_group       = true
  create_node_security_group          = true
  enable_default_security_group_rules = true

  # Additional security group rules for IPv6 testing
  cluster_security_group_additional_rules = {
    ingress_ipv6_https = {
      description      = "HTTPS access via IPv6"
      type             = "ingress"
      from_port        = 443
      to_port          = 443
      protocol         = "tcp"
      ipv6_cidr_blocks = ["::/0"]
    }
  }

  node_security_group_additional_rules = {
    ingress_ipv6_nodeport = {
      description      = "NodePort services via IPv6"
      type             = "ingress"
      from_port        = 30000
      to_port          = 32767
      protocol         = "tcp"
      ipv6_cidr_blocks = ["2001:db8::/32"] # Example IPv6 range
    }
  }

  # Access Configuration - Private cluster with ALB access
  enable_public_access  = false  # No public internet access
  enable_private_access = true   # Private endpoint only
  public_access_cidrs   = []     # No public access

  # IAM Configuration
  create_cluster_iam_role   = true
  create_node_iam_resources = true

  # Logging
  enable_cluster_logging = true
  cluster_log_types      = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
  log_retention_days     = 7

  # Encryption
  enable_encryption       = true
  kms_key_deletion_window = 7

  # IRSA
  enable_irsa = true
  enable_cluster_creator_admin_permissions = true

  # Node Groups - Private cluster with 2 nodes
  eks_managed_node_groups = {
    private_nodes = {
      instance_types = ["t3.small"]  # Reliable for private clusters
      capacity_type  = "ON_DEMAND"
      min_size       = 2
      max_size       = 2
      desired_size   = 2
      ami_type       = "BOTTLEROCKET_x86_64"  # Bottlerocket for container-optimized performance
      disk_size      = 20

      labels = {
        Environment = "test"
        NodeGroup   = "private-nodes"
        IPv6Enabled = "true"
        OS          = "amazon-linux-2"
        ClusterType = "private"
      }

      # Remote access configuration
      remote_access = {}
    }
  }

  # Addons with IPv6 support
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
      # IPv6 configuration will be handled automatically by the module
    }
    aws-ebs-csi-driver = {
      enabled     = true
      most_recent = true
    }
  }

  # Windows support - disabled (using Bottlerocket Linux instead)
  enable_windows_support = false

  tags = {
    Environment = "test"
    Project     = "eks-ipv6-test"
    ManagedBy   = "terraform"
    IPv6Enabled = "true"
  }
}
