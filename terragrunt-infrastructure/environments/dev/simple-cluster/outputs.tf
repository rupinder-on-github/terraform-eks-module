# outputs.tf
# Outputs for VPC + EKS infrastructure

# VPC Outputs
output "vpc_id" {
  description = "ID of the VPC"
  value       = module.vpc.vpc_id
}

output "vpc_cidr_block" {
  description = "CIDR block of the VPC"
  value       = module.vpc.vpc_cidr_block
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = module.vpc.public_subnets
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = module.vpc.private_subnets
}

# EKS Outputs
output "cluster_id" {
  description = "EKS cluster ID"
  value       = module.eks.cluster_id
}

output "cluster_arn" {
  description = "EKS cluster ARN"
  value       = module.eks.cluster_arn
}

output "cluster_name" {
  description = "EKS cluster name"
  value       = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "Endpoint for EKS control plane"
  value       = module.eks.cluster_endpoint
}

output "cluster_version" {
  description = "The Kubernetes server version for the EKS cluster"
  value       = module.eks.cluster_version
}

output "cluster_status" {
  description = "Status of the EKS cluster"
  value       = module.eks.cluster_status
}

output "oidc_provider_arn" {
  description = "The ARN of the OIDC Provider for IRSA"
  value       = module.eks.oidc_provider_arn
}

# Bastion Outputs
output "bastion_instance_id" {
  description = "ID of the bastion host instance"
  value       = var.bastion_public_key != "" ? aws_instance.bastion[0].id : null
}

output "bastion_public_ip" {
  description = "Public IP of the bastion host"
  value       = var.bastion_public_key != "" ? aws_instance.bastion[0].public_ip : null
}

# Access Instructions
output "cluster_access_instructions" {
  description = "Instructions for accessing the EKS cluster"
  value = {
    kubectl_config = "aws eks update-kubeconfig --region ${var.aws_region} --name ${var.cluster_name}"
    kubectl_test = "kubectl get nodes"
    bastion_ssh = var.bastion_public_key != "" ? "ssh -i ~/.ssh/your-key ec2-user@${aws_instance.bastion[0].public_ip}" : "No bastion created"
  }
}

# Terragrunt Info
output "terragrunt_info" {
  description = "Terragrunt management information"
  value = {
    message = "Infrastructure managed by Terragrunt with organized inputs!"
    cluster = var.cluster_name
    environment = "dev"
    managed_by = "terragrunt"
    vpc_id = module.vpc.vpc_id
    region = var.aws_region
  }
}

