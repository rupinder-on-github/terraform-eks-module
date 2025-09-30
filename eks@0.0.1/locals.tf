# locals.tf
# Simplified locals without complex conditionals

locals {
  # Basic cluster configuration
  cluster_name = var.cluster_name
  
  # IPv6/IPv4 configuration
  ip_family         = var.enable_ipv6 ? "ipv6" : "ipv4"
  service_ipv4_cidr = var.enable_ipv6 ? null : var.service_ipv4_cidr
  service_ipv6_cidr = var.enable_ipv6 ? var.service_ipv6_cidr : null
  
  # Always use user-provided additional rules (no complex conditionals)
  final_cluster_security_group_rules = var.cluster_security_group_additional_rules
  final_node_security_group_rules = var.node_security_group_additional_rules

  # Addons configuration
  final_addons = var.cluster_addons
  
  # Node groups with proper subnet assignment
  node_groups = {
    for k, v in var.eks_managed_node_groups : k => merge(v, {
      subnet_ids = v.subnet_ids != null ? v.subnet_ids : var.private_subnet_ids
    })
  }
  
  # Common tags with module-specific additions
  common_tags = merge(var.tags, {
    Module      = "eks"
    ManagedBy   = "terraform"
    IPv6Enabled = var.enable_ipv6 ? "true" : "false"
  })
}