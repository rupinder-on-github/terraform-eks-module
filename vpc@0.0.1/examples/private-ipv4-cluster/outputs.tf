# examples/private-ipv4-cluster/outputs.tf

output "vpc_id" {
  description = "ID of the VPC"
  value       = module.vpc.vpc_id
}

output "vpc_cidr" {
  description = "CIDR block of the VPC"
  value       = module.vpc.vpc_cidr_block
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = module.vpc.private_subnet_ids
}

output "cluster_name" {
  description = "Name of the EKS cluster"
  value       = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "Endpoint for EKS control plane (private)"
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

output "bastion_public_ip" {
  description = "Public IP of the bastion host"
  value       = aws_instance.bastion.public_ip
}

output "bastion_ssh_command" {
  description = "SSH command to connect to bastion"
  value       = "ssh -i ~/.ssh/private-eks-bastion-key ec2-user@${aws_instance.bastion.public_ip}"
}

output "kubectl_setup_commands" {
  description = "Commands to run on bastion to access cluster"
  value = <<-EOT
    # SSH to bastion:
    ssh -i ~/.ssh/private-eks-bastion-key ec2-user@${aws_instance.bastion.public_ip}
    
    # Configure kubectl:
    aws eks update-kubeconfig --region us-east-2 --name private-ipv4-cluster
    
    # Test cluster:
    kubectl get nodes
    kubectl get pods --all-namespaces
  EOT
}

output "network_summary" {
  description = "Summary of network configuration"
  value       = module.vpc.network_summary
}
