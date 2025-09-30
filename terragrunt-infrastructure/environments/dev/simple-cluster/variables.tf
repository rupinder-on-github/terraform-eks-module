# variables.tf
# Variables for clean VPC + EKS infrastructure

# Note: All values are provided via Terragrunt inputs

variable "aws_region" {
  description = "AWS region"
  type        = string
}

variable "vpc_name" {
  description = "Name of the VPC"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
}

variable "enable_ipv6" {
  description = "Enable IPv6 support"
  type        = bool
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  type        = list(string)
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets"
  type        = list(string)
}

variable "enable_nat_gateway" {
  description = "Enable NAT Gateway"
  type        = bool
}

variable "single_nat_gateway" {
  description = "Use single NAT Gateway"
  type        = bool
}

variable "enable_flow_logs" {
  description = "Enable VPC flow logs"
  type        = bool
}

variable "flow_logs_retention_days" {
  description = "Flow logs retention days"
  type        = number
}

variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
}

variable "cluster_version" {
  description = "EKS cluster version"
  type        = string
}

variable "create_cluster_security_group" {
  description = "Create cluster security group"
  type        = bool
}

variable "create_node_security_group" {
  description = "Create node security group"
  type        = bool
}

variable "enable_default_security_group_rules" {
  description = "Enable default security group rules"
  type        = bool
}

variable "enable_public_access" {
  description = "Enable public access to cluster"
  type        = bool
}

variable "enable_private_access" {
  description = "Enable private access to cluster"
  type        = bool
}

variable "public_access_cidrs" {
  description = "CIDR blocks for public access"
  type        = list(string)
}

variable "create_cluster_iam_role" {
  description = "Create cluster IAM role"
  type        = bool
}

variable "create_node_iam_resources" {
  description = "Create node IAM resources"
  type        = bool
}

variable "enable_encryption" {
  description = "Enable encryption"
  type        = bool
}

variable "kms_key_deletion_window" {
  description = "KMS key deletion window"
  type        = number
}

variable "enable_irsa" {
  description = "Enable IRSA"
  type        = bool
}

variable "enable_cluster_creator_admin_permissions" {
  description = "Enable cluster creator admin permissions"
  type        = bool
}

variable "enable_cluster_logging" {
  description = "Enable cluster logging"
  type        = bool
}

variable "cluster_log_types" {
  description = "Cluster log types"
  type        = list(string)
}

variable "log_retention_days" {
  description = "Log retention days"
  type        = number
}

variable "enable_windows_support" {
  description = "Enable Windows support"
  type        = bool
}

variable "eks_managed_node_groups" {
  description = "EKS managed node groups"
  type        = any
}

variable "cluster_addons" {
  description = "EKS cluster addons"
  type        = any
}

variable "bastion_public_key" {
  description = "Bastion public key"
  type        = string
}

