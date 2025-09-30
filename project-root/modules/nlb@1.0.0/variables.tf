# NLB Module Variables
# Based on flexible-elb-cluster structure

variable "name_prefix" {
  description = "Prefix for naming resources"
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC where the NLB will be created"
  type        = string
}

variable "public_subnet_ids" {
  description = "List of public subnet IDs for the NLB"
  type        = list(string)
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs for the NLB"
  type        = list(string)
}

variable "create_nlb" {
  description = "Whether to create a Network Load Balancer"
  type        = bool
  default     = false
}

variable "import_existing_nlb" {
  description = "Whether to import an existing NLB"
  type        = bool
  default     = false
}

variable "existing_nlb_name" {
  description = "Name of existing NLB to import"
  type        = string
  default     = ""
}

variable "nlb_internal" {
  description = "Whether the NLB should be internal"
  type        = bool
  default     = false
}

variable "nlb_enable_deletion_protection" {
  description = "Enable deletion protection for NLB"
  type        = bool
  default     = true
}

variable "nlb_enable_cross_zone_load_balancing" {
  description = "Enable cross-zone load balancing for NLB"
  type        = bool
  default     = true
}

variable "enable_ipv6" {
  description = "Enable IPv6 support"
  type        = bool
  default     = false
}

variable "existing_nodeport" {
  description = "NodePort number for existing ingress setup"
  type        = number
  default     = 30443
}

variable "health_check_path" {
  description = "Health check path for target groups"
  type        = string
  default     = "/healthz"
}

variable "target_group_deregistration_delay" {
  description = "Deregistration delay for target groups"
  type        = number
  default     = 300
}

# Migration Variables
variable "migration_active_target" {
  description = "Active target group for migration (ipv4 or ipv6)"
  type        = string
  default     = "ipv4"
  validation {
    condition     = contains(["ipv4", "ipv6"], var.migration_active_target)
    error_message = "migration_active_target must be either 'ipv4' or 'ipv6'."
  }
}

variable "enable_canary_testing" {
  description = "Enable canary testing with secondary listener"
  type        = bool
  default     = false
}

variable "enable_migration_testing" {
  description = "Enable migration testing with additional listeners"
  type        = bool
  default     = false
}

variable "alternative_https_port" {
  description = "Alternative HTTPS port for testing during migration"
  type        = number
  default     = 8443
}

variable "canary_port" {
  description = "Port for canary testing listener"
  type        = number
  default     = 8443
}

# TLS Termination Variables
variable "migration_tls_mode" {
  description = "TLS termination mode (nlb or ingress)"
  type        = string
  default     = "nlb"
  validation {
    condition     = contains(["nlb", "ingress"], var.migration_tls_mode)
    error_message = "migration_tls_mode must be either 'nlb' or 'ingress'."
  }
}

variable "ssl_certificate_arn" {
  description = "ARN of SSL certificate for NLB TLS termination"
  type        = string
  default     = ""
}

variable "ssl_policy" {
  description = "SSL policy for NLB TLS termination"
  type        = string
  default     = "ELBSecurityPolicy-TLS-1-2-2017-01"
}

variable "enable_nlb_testing" {
  description = "Enable NLB testing features"
  type        = bool
  default     = false
}

variable "tags" {
  description = "A map of tags to assign to the resources"
  type        = map(string)
  default     = {}
}
