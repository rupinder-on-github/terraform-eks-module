# variables.tf
variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
}

variable "cluster_version" {
  description = "Kubernetes version for the EKS cluster"
  type        = string
  default     = "1.28"
}

variable "vpc_id" {
  description = "VPC ID where the cluster will be created"
  type        = string
}

variable "subnet_ids" {
  description = "List of subnet IDs for the cluster control plane"
  type        = list(string)
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs for worker nodes"
  type        = list(string)
}

# IPv6/IPv4 Configuration
variable "enable_ipv6" {
  description = "Enable IPv6 for the cluster"
  type        = bool
  default     = false
}

variable "service_ipv6_cidr" {
  description = "IPv6 CIDR block for Kubernetes services"
  type        = string
  default     = null
}

variable "service_ipv4_cidr" {
  description = "IPv4 CIDR block for Kubernetes services"
  type        = string
  default     = null
}

# Security Group Configuration
variable "create_cluster_security_group" {
  description = "Create security group for the cluster"
  type        = bool
  default     = true
}

variable "create_node_security_group" {
  description = "Create security group for the nodes"
  type        = bool
  default     = true
}

variable "enable_default_security_group_rules" {
  description = "Enable default security group rules"
  type        = bool
  default     = true
}

variable "additional_cluster_security_group_ids" {
  description = "Additional security group IDs for the cluster"
  type        = list(string)
  default     = []
}

variable "cluster_security_group_additional_rules" {
  description = "Map of additional security group rules to add to the cluster security group created. Set `source_node_security_group = true` inside rules to set the `node_security_group` as source"
  type        = any
  default     = {}
}

variable "node_security_group_additional_rules" {
  description = "Map of additional security group rules to add to the node security group created. Set `source_cluster_security_group = true` inside rules to set the `cluster_security_group` as source"
  type        = any
  default     = {}
}

# IAM Configuration
variable "create_cluster_iam_role" {
  description = "Create IAM role for the cluster"
  type        = bool
  default     = true
}

variable "cluster_iam_role_arn" {
  description = "Existing IAM role ARN for the cluster"
  type        = string
  default     = null
}

variable "create_node_iam_resources" {
  description = "Create IAM resources for EKS managed node groups"
  type        = bool
  default     = true
}

# Access Configuration
variable "enable_public_access" {
  description = "Enable public API server endpoint"
  type        = bool
  default     = true
}

variable "enable_private_access" {
  description = "Enable private API server endpoint"
  type        = bool
  default     = false
}

variable "public_access_cidrs" {
  description = "CIDR blocks that can access the public API server endpoint"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

# Encryption Configuration
variable "enable_encryption" {
  description = "Enable envelope encryption for Kubernetes secrets"
  type        = bool
  default     = true
}

variable "kms_key_deletion_window" {
  description = "KMS key deletion window in days"
  type        = number
  default     = 7
}

# Logging Configuration
variable "enable_cluster_logging" {
  description = "Enable cluster logging"
  type        = bool
  default     = true
}

variable "cluster_log_types" {
  description = "List of cluster log types to enable"
  type        = list(string)
  default     = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
}

variable "log_retention_days" {
  description = "CloudWatch log group retention in days"
  type        = number
  default     = 7
}

# IRSA Configuration
variable "enable_irsa" {
  description = "Enable IAM Roles for Service Accounts"
  type        = bool
  default     = true
}

# Node Group Configuration
variable "eks_managed_node_groups" {
  description = "Map of EKS managed node group configurations"
  type = map(object({
    instance_types = optional(list(string), ["t3.medium"])
    capacity_type  = optional(string, "ON_DEMAND")
    min_size       = optional(number, 1)
    max_size       = optional(number, 5)
    desired_size   = optional(number, 2)
    ami_type       = optional(string, "AL2_x86_64")
    disk_size      = optional(number, 50)
    labels         = optional(map(string), {})
    taints = optional(map(object({
      key    = string
      value  = optional(string)
      effect = string
    })), {})
    subnet_ids = optional(list(string))
    update_config = optional(object({
      max_unavailable_percentage = optional(number, 25)
    }), {})
    remote_access = optional(object({
      ec2_ssh_key               = optional(string)
      source_security_group_ids = optional(list(string))
    }))
    enable_bootstrap_user_data = optional(bool, true)
    pre_bootstrap_user_data    = optional(string, "")
    post_bootstrap_user_data   = optional(string, "")
  }))
  default = {
    default = {
      instance_types = ["t3.medium"]
      capacity_type  = "ON_DEMAND"
      min_size       = 1
      max_size       = 5
      desired_size   = 2
      ami_type       = "AL2_x86_64"
      disk_size      = 50
    }
  }
}

# Addon Configuration
variable "cluster_addons" {
  description = "Map of cluster addon configurations"
  type = map(object({
    enabled                     = optional(bool, true)
    addon_version               = optional(string)
    most_recent                 = optional(bool, true)
    resolve_conflicts_on_create = optional(string, "OVERWRITE")
    resolve_conflicts_on_update = optional(string, "OVERWRITE")
    service_account_role_arn    = optional(string)
    configuration_values        = optional(string)
    preserve                    = optional(bool, true)
    timeouts = optional(object({
      create = optional(string)
      update = optional(string)
      delete = optional(string)
    }), {})
  }))
  default = {
    coredns = {
      enabled                     = true
      most_recent                 = true
      resolve_conflicts_on_create = "OVERWRITE"
      resolve_conflicts_on_update = "OVERWRITE"
    }
    kube-proxy = {
      enabled                     = true
      most_recent                 = true
      resolve_conflicts_on_create = "OVERWRITE"
      resolve_conflicts_on_update = "OVERWRITE"
    }
    vpc-cni = {
      enabled                     = true
      most_recent                 = true
      resolve_conflicts_on_create = "OVERWRITE"
      resolve_conflicts_on_update = "OVERWRITE"
    }
    aws-ebs-csi-driver = {
      enabled                     = true
      most_recent                 = true
      resolve_conflicts_on_create = "OVERWRITE"
      resolve_conflicts_on_update = "OVERWRITE"
    }
    aws-efs-csi-driver = {
      enabled                     = false
      most_recent                 = true
      resolve_conflicts_on_create = "OVERWRITE"
      resolve_conflicts_on_update = "OVERWRITE"
    }
  }
}

# Access Entries Configuration
variable "enable_cluster_creator_admin_permissions" {
  description = "Enable cluster creator admin permissions"
  type        = bool
  default     = true
}

variable "access_entries" {
  description = "Map of access entries for the cluster"
  type = map(object({
    principal_arn     = string
    kubernetes_groups = optional(list(string))
    type              = optional(string, "STANDARD")
    user_name         = optional(string)
    policy_associations = optional(map(object({
      policy_arn = string
      access_scope = object({
        type       = string
        namespaces = optional(list(string))
      })
    })), {})
  }))
  default = {}
}

# Tags
variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default     = {}
}

# Windows Node Support
variable "enable_windows_support" {
  description = "Enable Windows node support (adds windows VPC CNI addon)"
  type        = bool
  default     = false
}
