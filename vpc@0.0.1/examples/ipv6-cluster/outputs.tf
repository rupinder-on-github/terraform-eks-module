# examples/ipv6-cluster/outputs.tf

output "vpc_id" {
  description = "ID of the VPC"
  value       = module.vpc.vpc_id
}

output "vpc_cidr" {
  description = "CIDR block of the VPC"
  value       = module.vpc.vpc_cidr_block
}

output "vpc_ipv6_cidr" {
  description = "IPv6 CIDR block of the VPC"
  value       = module.vpc.vpc_ipv6_cidr_block
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = module.vpc.private_subnet_ids
}

output "public_subnet_ipv6_cidrs" {
  description = "IPv6 CIDR blocks of the public subnets"
  value       = module.vpc.public_subnet_ipv6_cidr_blocks
}

output "private_subnet_ipv6_cidrs" {
  description = "IPv6 CIDR blocks of the private subnets"
  value       = module.vpc.private_subnet_ipv6_cidr_blocks
}

output "cluster_name" {
  description = "Name of the EKS cluster"
  value       = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "Endpoint for EKS control plane"
  value       = module.eks.cluster_endpoint
}

output "cluster_security_group_id" {
  description = "Security group ID attached to the EKS cluster"
  value       = module.eks.cluster_security_group_id
}

output "node_security_group_id" {
  description = "Security group ID attached to the EKS node group"
  value       = module.eks.node_security_group_id
}

output "cluster_iam_role_arn" {
  description = "IAM role ARN associated with EKS cluster"
  value       = module.eks.cluster_iam_role_arn
}

output "oidc_provider_arn" {
  description = "The ARN of the OIDC Provider if enabled"
  value       = module.eks.oidc_provider_arn
}

output "cluster_ip_family" {
  description = "The IP family used by the cluster"
  value       = module.eks.cluster_ip_family
}

output "cluster_service_cidr" {
  description = "The CIDR block where Kubernetes pod and service IP addresses are assigned"
  value       = module.eks.cluster_service_cidr
}

output "network_summary" {
  description = "Summary of network configuration"
  value       = module.vpc.network_summary
}

output "ipv6_configuration" {
  description = "IPv6 configuration summary"
  value = {
    enabled                = true
    vpc_ipv6_cidr         = module.vpc.vpc_ipv6_cidr_block
    public_subnet_ipv6    = module.vpc.public_subnet_ipv6_cidr_blocks
    private_subnet_ipv6   = module.vpc.private_subnet_ipv6_cidr_blocks
    cluster_ip_family     = module.eks.cluster_ip_family
    cluster_service_cidr  = module.eks.cluster_service_cidr
  }
}

# Bastion and ALB outputs
output "bastion_public_ip" {
  description = "Public IP of the bastion host"
  value       = aws_instance.bastion.public_ip
}

output "bastion_ipv6_address" {
  description = "IPv6 address of the bastion host"
  value       = aws_instance.bastion.ipv6_addresses
}

output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = aws_lb.main.dns_name
}

output "alb_zone_id" {
  description = "Zone ID of the Application Load Balancer"
  value       = aws_lb.main.zone_id
}

output "cluster_access_instructions" {
  description = "Instructions for accessing the private cluster"
  value = <<-EOT
    # SSH to bastion host:
    ssh -i ~/.ssh/your-key ec2-user@${aws_instance.bastion.public_ip}
    
    # From bastion, configure kubectl:
    aws eks update-kubeconfig --region us-east-2 --name test-ipv6-cluster
    kubectl get nodes
    
    # ALB endpoint (for applications):
    http://${aws_lb.main.dns_name}
  EOT
}
