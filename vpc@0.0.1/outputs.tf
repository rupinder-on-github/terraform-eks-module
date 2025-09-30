# outputs.tf
# VPC Module Outputs

# VPC Outputs
output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.main.id
}

output "vpc_arn" {
  description = "ARN of the VPC"
  value       = aws_vpc.main.arn
}

output "vpc_cidr_block" {
  description = "CIDR block of the VPC"
  value       = aws_vpc.main.cidr_block
}

output "vpc_ipv6_cidr_block" {
  description = "IPv6 CIDR block of the VPC"
  value       = var.enable_ipv6 ? aws_vpc.main.ipv6_cidr_block : null
}

output "vpc_ipv6_association_id" {
  description = "Association ID for the IPv6 CIDR block"
  value       = var.enable_ipv6 ? aws_vpc.main.ipv6_association_id : null
}

# Internet Gateway Outputs
output "internet_gateway_id" {
  description = "ID of the Internet Gateway"
  value       = aws_internet_gateway.main.id
}

output "internet_gateway_arn" {
  description = "ARN of the Internet Gateway"
  value       = aws_internet_gateway.main.arn
}

# Egress-only Internet Gateway Outputs
output "egress_only_internet_gateway_id" {
  description = "ID of the Egress-only Internet Gateway"
  value       = var.enable_ipv6 ? aws_egress_only_internet_gateway.main[0].id : null
}

# Public Subnet Outputs
output "public_subnet_ids" {
  description = "List of public subnet IDs"
  value       = aws_subnet.public[*].id
}

output "public_subnet_arns" {
  description = "List of public subnet ARNs"
  value       = aws_subnet.public[*].arn
}

output "public_subnet_cidr_blocks" {
  description = "List of public subnet CIDR blocks"
  value       = aws_subnet.public[*].cidr_block
}

output "public_subnet_ipv6_cidr_blocks" {
  description = "List of public subnet IPv6 CIDR blocks"
  value       = var.enable_ipv6 ? aws_subnet.public[*].ipv6_cidr_block : []
}

output "public_subnet_availability_zones" {
  description = "List of availability zones for public subnets"
  value       = aws_subnet.public[*].availability_zone
}

# Private Subnet Outputs
output "private_subnet_ids" {
  description = "List of private subnet IDs"
  value       = aws_subnet.private[*].id
}

output "private_subnet_arns" {
  description = "List of private subnet ARNs"
  value       = aws_subnet.private[*].arn
}

output "private_subnet_cidr_blocks" {
  description = "List of private subnet CIDR blocks"
  value       = aws_subnet.private[*].cidr_block
}

output "private_subnet_ipv6_cidr_blocks" {
  description = "List of private subnet IPv6 CIDR blocks"
  value       = var.enable_ipv6 ? aws_subnet.private[*].ipv6_cidr_block : []
}

output "private_subnet_availability_zones" {
  description = "List of availability zones for private subnets"
  value       = aws_subnet.private[*].availability_zone
}

# NAT Gateway Outputs
output "nat_gateway_ids" {
  description = "List of NAT Gateway IDs"
  value       = var.enable_nat_gateway ? aws_nat_gateway.main[*].id : []
}

output "nat_gateway_allocation_ids" {
  description = "List of Elastic IP allocation IDs for NAT Gateways"
  value       = var.enable_nat_gateway ? aws_eip.nat[*].id : []
}

output "nat_gateway_public_ips" {
  description = "List of public IPs for NAT Gateways"
  value       = var.enable_nat_gateway ? aws_eip.nat[*].public_ip : []
}

# Route Table Outputs
output "public_route_table_id" {
  description = "ID of the public route table"
  value       = aws_route_table.public.id
}

output "private_route_table_ids" {
  description = "List of private route table IDs"
  value       = aws_route_table.private[*].id
}

# Availability Zones
output "availability_zones" {
  description = "List of availability zones used"
  value       = data.aws_availability_zones.available.names
}

# VPC Flow Logs Outputs
output "vpc_flow_logs_id" {
  description = "ID of the VPC Flow Logs"
  value       = var.enable_flow_logs ? aws_flow_log.vpc[0].id : null
}

output "vpc_flow_logs_log_group_name" {
  description = "Name of the CloudWatch Log Group for VPC Flow Logs"
  value       = var.enable_flow_logs ? aws_cloudwatch_log_group.vpc_flow_logs[0].name : null
}

# Convenience Outputs for EKS
output "eks_cluster_subnet_ids" {
  description = "Subnet IDs suitable for EKS cluster control plane (public + private)"
  value       = concat(aws_subnet.public[*].id, aws_subnet.private[*].id)
}

output "eks_node_group_subnet_ids" {
  description = "Subnet IDs suitable for EKS node groups (private subnets)"
  value       = aws_subnet.private[*].id
}

# Network Configuration Summary
output "network_summary" {
  description = "Summary of network configuration"
  value = {
    vpc_id                    = aws_vpc.main.id
    vpc_cidr                 = aws_vpc.main.cidr_block
    ipv6_enabled             = var.enable_ipv6
    ipv6_cidr                = var.enable_ipv6 ? aws_vpc.main.ipv6_cidr_block : null
    public_subnets_count     = length(aws_subnet.public)
    private_subnets_count    = length(aws_subnet.private)
    nat_gateways_count       = var.enable_nat_gateway ? length(aws_nat_gateway.main) : 0
    availability_zones_used  = length(distinct(concat(aws_subnet.public[*].availability_zone, aws_subnet.private[*].availability_zone)))
  }
}
