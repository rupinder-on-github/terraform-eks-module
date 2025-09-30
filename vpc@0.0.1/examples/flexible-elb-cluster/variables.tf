# variables.tf
# Variables for flexible ELB cluster

variable "aws_region" {
  description = "AWS region for resources"
  type        = string
  default     = "us-east-2"
}

variable "bastion_public_key" {
  description = "Public key for bastion host SSH access"
  type        = string
  default     = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQDXB3hc3jBIqt5/+oNhfEXgIXbscbmHhA8yDX1oHGZgD/rGXYFtC4JbWryLq2cX8CEXLxeIKIzeGo8Q5lU2giIqmERxHxi77b2TQ2SY6+yoxQ5zrhATG5aaPX583RgmIbll/5rDxY3RJ5Cm2sL4vUaRUwc0LnJtTxaxfKt4gwpeIrrqoiaMdxs5jQwEFlQYDc6adDLOde1yzFSiIUMEAKpWXsH2GxnVgtNrHmpF75JTkH7hQmADjZXLAk+lEsCm+0mdb+pSzEnJqZ1SC90XGHV+S2v+jGuYDyKHMMaZ1Je2M7wX/rk8L2Pbakl3Kjw4eJYgi+5j3ypfvYyzoK2egy3H rupindersingh@XE-USA-IT-00108"
}

variable "use_nodeport_approach" {
  description = "Use existing NodePort approach (true) or new direct ingress approach (false)"
  type        = bool
  default     = false  # Default to new approach
}

variable "enable_ingress_nginx" {
  description = "Enable Ingress Nginx controller installation via Helm"
  type        = bool
  default     = false  # Disabled by default for manual ArgoCD installation
}

variable "create_existing_style_alb" {
  description = "Create ALB with NodePort target groups (existing approach)"
  type        = bool
  default     = true  # Enable for testing both approaches
}

variable "existing_nodeport" {
  description = "NodePort number for existing ingress setup"
  type        = number
  default     = 30443
}

# Network Load Balancer Variables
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

variable "canary_port" {
  description = "Port for canary testing listener"
  type        = number
  default     = 8443
}

variable "target_group_deregistration_delay" {
  description = "Deregistration delay for target groups"
  type        = number
  default     = 300
}

variable "health_check_path" {
  description = "Health check path for target groups"
  type        = string
  default     = "/healthz"
}

# Existing Cluster Integration
variable "attach_existing_cluster_nodes" {
  description = "Attach existing cluster nodes to instance target group"
  type        = bool
  default     = false
}

variable "existing_cluster_name" {
  description = "Name of existing EKS cluster to attach"
  type        = string
  default     = ""
}

# DNS Variables
variable "create_route53_record" {
  description = "Create Route53 DNS record"
  type        = bool
  default     = false
}

variable "route53_zone_id" {
  description = "Route53 hosted zone ID"
  type        = string
  default     = ""
}

variable "domain_name" {
  description = "Domain name for the load balancer (e.g., xyz.local)"
  type        = string
  default     = ""
}

variable "enable_sample_app" {
  description = "Deploy sample application for testing"
  type        = bool
  default     = false  # Disabled by default
}

# NLB Testing Variables
variable "enable_nlb_testing" {
  description = "Enable NLB testing with mock backend services"
  type        = bool
  default     = false
}

variable "test_ssl_cert_pem" {
  description = "PEM-encoded SSL certificate for testing (self-signed)"
  type        = string
  default     = ""
  sensitive   = true
}

variable "test_ssl_key_pem" {
  description = "PEM-encoded SSL private key for testing"
  type        = string
  default     = ""
  sensitive   = true
}
