#-------------------
# EKS Module Main Configuration
# Using terraform-aws-modules/eks/aws for robust EKS management

# Data sources
data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

# EKS Cluster using terraform-aws-modules/eks/aws
module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 20.0"

  # Basic cluster configuration
  cluster_name    = var.cluster_name
  cluster_version = var.cluster_version

  # VPC Configuration
  vpc_id                   = var.vpc_id
  subnet_ids               = var.subnet_ids
  control_plane_subnet_ids = var.subnet_ids

        # IPv6/IPv4 Configuration
        cluster_ip_family         = var.enable_ipv6 ? "ipv6" : "ipv4"
        cluster_service_ipv4_cidr = var.enable_ipv6 ? null : var.service_ipv4_cidr
        # cluster_service_ipv6_cidr is automatically assigned by AWS when IPv6 is enabled

  # API Endpoint Access
  cluster_endpoint_public_access       = var.enable_public_access
  cluster_endpoint_private_access      = var.enable_private_access
  cluster_endpoint_public_access_cidrs = var.public_access_cidrs

  # Security Groups
  create_cluster_security_group           = var.create_cluster_security_group
  create_node_security_group              = var.create_node_security_group
  cluster_additional_security_group_ids   = var.additional_cluster_security_group_ids

  # Security Group Rules
  cluster_security_group_additional_rules      = var.cluster_security_group_additional_rules
  node_security_group_additional_rules         = var.node_security_group_additional_rules
  node_security_group_enable_recommended_rules = var.enable_default_security_group_rules

  # IAM Configuration
  create_iam_role = var.create_cluster_iam_role
  iam_role_arn    = var.cluster_iam_role_arn

  # Encryption
  create_kms_key                  = var.enable_encryption
  kms_key_deletion_window_in_days = var.kms_key_deletion_window
  cluster_encryption_config = var.enable_encryption ? {
    resources = ["secrets"]
  } : {}

  # Logging
  create_cloudwatch_log_group            = var.enable_cluster_logging
  cloudwatch_log_group_retention_in_days = var.log_retention_days
  cluster_enabled_log_types              = var.enable_cluster_logging ? var.cluster_log_types : []

  # IRSA
  enable_irsa = var.enable_irsa

  # Access Configuration
  enable_cluster_creator_admin_permissions = var.enable_cluster_creator_admin_permissions
  access_entries                           = var.access_entries

  # EKS Managed Node Groups
  eks_managed_node_groups = var.eks_managed_node_groups

  # Create IPv6 CNI policy if IPv6 is enabled
  create_cni_ipv6_iam_policy = var.enable_ipv6

  # Cluster Add-ons
  cluster_addons = var.cluster_addons

  # Fargate Profiles
  fargate_profiles = var.fargate_profiles

  # Tags
  tags         = var.tags
  cluster_tags = var.tags
}

# Additional IAM policy for IPv6 support if needed
resource "aws_iam_role_policy" "additional_ipv6_policy" {
  for_each = var.enable_ipv6 && var.create_cluster_iam_role ? toset(keys(var.eks_managed_node_groups)) : toset([])

  name = "${var.cluster_name}-${each.key}-ipv6-policy"
  role = module.eks.eks_managed_node_groups[each.key].iam_role_name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ec2:AssignIpv6Addresses",
          "ec2:DescribeInstances",
          "ec2:DescribeInstanceTypes",
          "ec2:DescribeNetworkInterfaces",
          "ec2:DescribeSubnets",
          "ec2:UnassignIpv6Addresses"
        ]
        Resource = "*"
      }
    ]
  })
}