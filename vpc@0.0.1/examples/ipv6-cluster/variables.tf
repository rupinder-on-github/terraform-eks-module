# examples/ipv6-cluster/variables.tf

variable "aws_region" {
  description = "AWS region for resources"
  type        = string
  default     = "us-east-2"
}

variable "domain_name" {
  description = "Domain name for ALB (leave empty to skip Route53 records)"
  type        = string
  default     = ""
}

variable "route53_zone_id" {
  description = "Route53 hosted zone ID (required if domain_name is provided)"
  type        = string
  default     = ""
}

variable "bastion_public_key" {
  description = "Public key for bastion host SSH access (generate with: ssh-keygen -t rsa -b 2048)"
  type        = string
  default     = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQC..."  # Replace with your public key
}
