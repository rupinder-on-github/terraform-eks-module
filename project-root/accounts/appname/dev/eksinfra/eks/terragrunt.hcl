# EKS Terragrunt Configuration
# Based on flexible-elb-cluster structure

# Include environment variables
include "env" {
  path = "../env.hcl"
}

# Terraform configuration
terraform {
  source = "../../../../../modules/eks@1.0.0"
}

# Dependency on VPC
dependency "vpc" {
  config_path = "../vpc"
  
  mock_outputs = {
    vpc_id                        = "vpc-mock"
    private_subnet_ids           = ["subnet-mock1", "subnet-mock2"]
    public_subnet_ids            = ["subnet-mock3", "subnet-mock4"]
    eks_cluster_security_group_id = "sg-mock"
    eks_nodes_security_group_id   = "sg-mock"
  }
  
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

# Dependency on Bastion
dependency "bastion" {
  config_path = "../bastion"
  
  mock_outputs = {
    bastion_iam_role_arn = "arn:aws:iam::123456789012:role/mock-bastion-role"
  }
  
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

# Inputs for EKS module
inputs = {
  cluster_name = "flexible-elb-cluster-ipv6"
  cluster_version = "1.28"

  # VPC outputs from dependency
  vpc_id = dependency.vpc.outputs.vpc_id
  subnet_ids = dependency.vpc.outputs.private_subnet_ids
  private_subnet_ids = dependency.vpc.outputs.private_subnet_ids

  # IPv6 Configuration
  enable_ipv6 = true
  service_ipv4_cidr = "172.20.0.0/16"  # Required even with IPv6
  service_ipv6_cidr = "fd00:10:100::/108"  # IPv6 service CIDR
  
  # Security Groups
  create_cluster_security_group = true
  create_node_security_group = true
  enable_default_security_group_rules = true
  
  # Additional security group rules for flexible access
  cluster_security_group_additional_rules = {
    ingress_bastion_https = {
      description = "HTTPS access from bastion"
      type        = "ingress"
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = ["10.2.0.0/16"]
    }
  }
  
  node_security_group_additional_rules = {
    # NodePort range for existing approach
    ingress_nodeport_range = {
      description = "NodePort range for services"
      type        = "ingress"
      from_port   = 30000
      to_port     = 32767
      protocol    = "tcp"
      cidr_blocks = ["10.2.0.0/16"]  # Allow from VPC (ALB subnets)
    }
    # Specific port for your existing setup
    ingress_nodeport_30443 = {
      description = "NodePort 30443 for existing ingress"
      type        = "ingress"
      from_port   = 30443
      to_port     = 30443
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]  # Allow from ALB
    }
  }
  
  # Access Configuration - Private with bastion access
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
  
  # Access entries for EKS cluster
  access_entries = {
    bastion = {
      principal_arn = dependency.bastion.outputs.bastion_iam_role_arn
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
  
         # Node Groups - AL2023 for reliability
         eks_managed_node_groups = {
           main_nodes = {
             instance_types = ["t3.small"]
             capacity_type  = "ON_DEMAND"
             min_size       = 1
             max_size       = 4
             desired_size   = 1
             ami_type       = "BOTTLEROCKET_x86_64"
             disk_size      = 20
             labels = {
               Environment = "test"
               NodeGroup   = "main-nodes"
               Purpose     = "load-balancer-testing"
             }
             tags = {}
             remote_access = {}
             use_custom_launch_template = false
             launch_template = null
             max_unavailable_percentage = 25
           }
         }
  
  # Addons - Essential + Load Balancer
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
        # AWS Load Balancer Controller for IPv6 support
        # Note: aws-load-balancer-controller add-on not available for K8s 1.28
        # aws-load-balancer-controller = {
        #   enabled     = true
        #   most_recent = true
        # }
        # EFS CSI driver for shared storage
        # Note: aws-efs-csi-driver add-on causing timeout issues
        # aws-efs-csi-driver = {
        #   enabled     = true
        #   most_recent = true
        # }
  }
  
  # Windows support - disabled
  enable_windows_support = false
  
  # Tags
  tags = {
    Environment = "test"
    Project     = "eks-flexible-elb"
    ManagedBy   = "terragrunt"
  }
}
