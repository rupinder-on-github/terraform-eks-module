# ALB Module Variables
# Based on flexible-elb-cluster structure

variable "name_prefix" {
  description = "Prefix for naming resources"
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC where the ALB will be created"
  type        = string
}

variable "subnet_ids" {
  description = "List of subnet IDs for the ALB"
  type        = list(string)
}

variable "create_existing_style_alb" {
  description = "Create ALB with NodePort target groups (existing approach)"
  type        = bool
  default     = true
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

variable "enable_deletion_protection" {
  description = "Enable deletion protection for ALB"
  type        = bool
  default     = false
}

variable "tags" {
  description = "A map of tags to assign to the resources"
  type        = map(string)
  default     = {}
}
