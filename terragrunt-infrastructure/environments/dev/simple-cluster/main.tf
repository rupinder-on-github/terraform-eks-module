# main.tf
# Clean combined VPC + EKS infrastructure for Terragrunt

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

# Data sources
data "aws_caller_identity" "current" {}
data "aws_availability_zones" "available" {
  state = "available"
}

# Common tags local
locals {
  common_tags = {
    Environment = "dev"
    Project     = "eks-flexible-elb"
    ManagedBy   = "terragrunt"
  }
}

# ========================================
# VPC Module
# ========================================
module "vpc" {
  source = "terraform-aws-modules/vpc/aws"
  version = "~> 5.0"

  name = var.vpc_name
  cidr = var.vpc_cidr

  azs             = slice(data.aws_availability_zones.available.names, 0, 3)
  public_subnets  = var.public_subnet_cidrs
  private_subnets = var.private_subnet_cidrs

  # IPv6 support
  enable_ipv6 = var.enable_ipv6

  # NAT Gateway
  enable_nat_gateway = var.enable_nat_gateway
  single_nat_gateway = var.single_nat_gateway

  # DNS
  enable_dns_hostnames = true
  enable_dns_support   = true

  # Flow logs
  enable_flow_log = var.enable_flow_logs

  tags = local.common_tags

  public_subnet_tags = merge(local.common_tags, {
    "kubernetes.io/role/elb" = "1"
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
  })

  private_subnet_tags = merge(local.common_tags, {
    "kubernetes.io/role/internal-elb" = "1"
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
  })
}

# ========================================
# EKS Module
# ========================================
module "eks" {
  source = "terraform-aws-modules/eks/aws"
  version = "~> 20.0"

  cluster_name    = var.cluster_name
  cluster_version = var.cluster_version

  # VPC Configuration
  vpc_id     = module.vpc.vpc_id
  subnet_ids = var.enable_private_access ? module.vpc.private_subnets : module.vpc.public_subnets

  # IPv6 Configuration
  cluster_ip_family = var.enable_ipv6 ? "ipv6" : "ipv4"

  # Security Groups
  create_cluster_security_group = var.create_cluster_security_group
  create_node_security_group    = var.create_node_security_group

  # API endpoint access
  cluster_endpoint_public_access  = var.enable_public_access
  cluster_endpoint_private_access = var.enable_private_access
  cluster_endpoint_public_access_cidrs = var.public_access_cidrs

  # IAM Configuration
  create_iam_role = var.create_cluster_iam_role

  # Encryption
  create_kms_key = var.enable_encryption

  # Logging
  cluster_enabled_log_types = var.enable_cluster_logging ? var.cluster_log_types : []

  # IRSA
  enable_irsa = var.enable_irsa

  # Cluster access management
  enable_cluster_creator_admin_permissions = var.enable_cluster_creator_admin_permissions

  # Node Groups
  eks_managed_node_groups = var.eks_managed_node_groups

  # Addons
  cluster_addons = var.cluster_addons

  tags = local.common_tags
}

# ========================================
# Bastion Host (Optional)
# ========================================
resource "aws_security_group" "bastion" {
  count = var.bastion_public_key != "" ? 1 : 0

  name_prefix = "${var.cluster_name}-bastion-"
  vpc_id      = module.vpc.vpc_id
  description = "Security group for bastion host"

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "SSH access"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "All outbound traffic"
  }

  tags = merge(local.common_tags, {
    Name = "${var.cluster_name}-bastion-sg"
  })

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_key_pair" "bastion" {
  count = var.bastion_public_key != "" ? 1 : 0

  key_name   = "${var.cluster_name}-bastion-key"
  public_key = var.bastion_public_key

  tags = merge(local.common_tags, {
    Name = "${var.cluster_name}-bastion-key"
  })
}

data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }
}

resource "aws_instance" "bastion" {
  count = var.bastion_public_key != "" ? 1 : 0

  ami           = data.aws_ami.amazon_linux.id
  instance_type = "t3.micro"
  key_name      = aws_key_pair.bastion[0].key_name

  vpc_security_group_ids = [aws_security_group.bastion[0].id]
  subnet_id              = module.vpc.public_subnets[0]

  associate_public_ip_address = true

  tags = merge(local.common_tags, {
    Name = "${var.cluster_name}-bastion"
  })
}

