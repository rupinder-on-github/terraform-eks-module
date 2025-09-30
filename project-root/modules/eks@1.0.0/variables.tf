# EKS Module Variables
# Based on flexible-elb-cluster structure

# Cluster Configuration
variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
}

variable "cluster_version" {
  description = "Kubernetes version to use for the EKS cluster"
  type        = string
  default     = "1.28"
}

# VPC Configuration
variable "vpc_id" {
  description = "ID of the VPC where to create the EKS cluster"
  type        = string
}

variable "subnet_ids" {
  description = "List of subnet IDs where the EKS cluster will be created"
  type        = list(string)
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs for the EKS cluster"
  type        = list(string)
  default     = []
}

# IPv6 Configuration
variable "enable_ipv6" {
  description = "Enable IPv6 support for the EKS cluster"
  type        = bool
  default     = false
}

variable "service_ipv4_cidr" {
  description = "The CIDR block to assign Kubernetes service IP addresses from"
  type        = string
  default     = null
}

# Security Groups
variable "create_cluster_security_group" {
  description = "Whether to create a security group for the cluster"
  type        = bool
  default     = true
}

variable "create_node_security_group" {
  description = "Whether to create a security group for the node groups"
  type        = bool
  default     = true
}

variable "enable_default_security_group_rules" {
  description = "Whether to enable recommended security group rules"
  type        = bool
  default     = true
}

variable "additional_cluster_security_group_ids" {
  description = "List of additional security group IDs to attach to the cluster"
  type        = list(string)
  default     = []
}

variable "cluster_security_group_additional_rules" {
  description = "Additional security group rules for the cluster"
  type        = any
  default     = {}
}

variable "node_security_group_additional_rules" {
  description = "Additional security group rules for the node groups"
  type        = any
  default     = {}
}

# Access Configuration
variable "enable_private_access" {
  description = "Whether the Amazon EKS private API server endpoint is enabled"
  type        = bool
  default     = true
}

variable "enable_public_access" {
  description = "Whether the Amazon EKS public API server endpoint is enabled"
  type        = bool
  default     = false
}

variable "public_access_cidrs" {
  description = "List of CIDR blocks which can access the Amazon EKS public API server endpoint"
  type        = list(string)
  default     = []
}

# IAM Configuration
variable "create_cluster_iam_role" {
  description = "Whether to create an IAM role for the cluster"
  type        = bool
  default     = true
}

variable "cluster_iam_role_arn" {
  description = "ARN of the IAM role for the cluster"
  type        = string
  default     = null
}

variable "create_node_iam_resources" {
  description = "Whether to create IAM resources for node groups"
  type        = bool
  default     = true
}

# Logging
variable "enable_cluster_logging" {
  description = "Enable EKS cluster logging"
  type        = bool
  default     = true
}

variable "cluster_log_types" {
  description = "A list of the desired control plane logging to enable"
  type        = list(string)
  default     = ["api", "audit"]
}

variable "log_retention_days" {
  description = "Number of days to retain log events"
  type        = number
  default     = 7
}

# Encryption
variable "enable_encryption" {
  description = "Enable EKS cluster encryption"
  type        = bool
  default     = true
}

variable "kms_key_deletion_window" {
  description = "The waiting period, specified in number of days"
  type        = number
  default     = 7
}

# IRSA
variable "enable_irsa" {
  description = "Enable IAM Roles for Service Accounts"
  type        = bool
  default     = true
}

variable "enable_cluster_creator_admin_permissions" {
  description = "Whether to enable cluster creator admin permissions"
  type        = bool
  default     = true
}

# Access Entries
variable "access_entries" {
  description = "Map of access entries to add to the cluster"
  type        = any
  default     = {}
}

# Node Groups
variable "eks_managed_node_groups" {
  description = "Map of EKS managed node group definitions to create"
  type        = any
  default     = {}
}

# Fargate Profiles
variable "fargate_profiles" {
  description = "Map of Fargate profile definitions to create"
  type        = any
  default     = {}
}

# Add-ons
variable "cluster_addons" {
  description = "Map of cluster addon configurations to enable for the cluster"
  type        = any
  default = {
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
}

# Windows Support
variable "enable_windows_support" {
  description = "Enable Windows support"
  type        = bool
  default     = false
}

# Tags
variable "tags" {
  description = "A map of tags to assign to the resource"
  type        = map(string)
  default     = {}
}