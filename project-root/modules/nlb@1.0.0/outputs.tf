# NLB Module Outputs
# Based on flexible-elb-cluster structure

output "nlb_dns_name" {
  description = "DNS name of the Network Load Balancer"
  value       = var.create_nlb ? aws_lb.main_nlb[0].dns_name : "NLB not created"
}

output "nlb_zone_id" {
  description = "Zone ID of the Network Load Balancer"
  value       = var.create_nlb ? aws_lb.main_nlb[0].zone_id : "NLB not created"
}

output "nlb_arn" {
  description = "ARN of the Network Load Balancer"
  value       = var.create_nlb ? aws_lb.main_nlb[0].arn : "NLB not created"
}

output "ipv4_target_group_arn" {
  description = "ARN of IPv4 instance-based target group"
  value       = var.create_nlb ? aws_lb_target_group.ipv4_instance_http[0].arn : "NLB not created"
}

output "ipv6_target_group_arn" {
  description = "ARN of IPv6 IP-based target group"
  value       = var.create_nlb ? aws_lb_target_group.ipv6_ip_https[0].arn : "NLB not created"
}

output "migration_active_target" {
  description = "Currently active target group"
  value       = var.migration_active_target
}

output "migration_tls_mode" {
  description = "Current TLS termination mode"
  value       = var.migration_tls_mode
}

output "nlb_testing_info" {
  description = "NLB testing information"
  value = var.enable_nlb_testing ? {
    http_test_url = "http://${var.create_nlb ? aws_lb.main_nlb[0].dns_name : "nlb-not-created"}:80"
    https_test_url = "https://${var.create_nlb ? aws_lb.main_nlb[0].dns_name : "nlb-not-created"}:8443"
    primary_url = "https://${var.create_nlb ? aws_lb.main_nlb[0].dns_name : "nlb-not-created"}:443"
    test_command = "./test-nlb-setup.sh full-test"
  } : {
    message = "NLB testing disabled"
  }
}

output "listeners" {
  description = "Map of NLB listeners"
  value = var.create_nlb ? {
    https_primary = {
      arn = aws_lb_listener.https_primary[0].arn
      port = 443
      protocol = var.migration_tls_mode == "nlb" ? "TLS" : "TCP"
      target_group = local.active_target_group_arn
    }
    http_forward = {
      arn = aws_lb_listener.http_forward[0].arn
      port = 80
      protocol = "TCP"
      action = "forward"
    }
    https_testing = var.enable_canary_testing ? {
      arn = aws_lb_listener.https_testing[0].arn
      port = var.canary_port
      protocol = var.migration_tls_mode == "nlb" ? "TLS" : "TCP"
      target_group = local.testing_target_group_arn
    } : null
    https_alternative = var.enable_migration_testing ? {
      arn = aws_lb_listener.https_alternative[0].arn
      port = var.alternative_https_port
      protocol = var.migration_tls_mode == "nlb" ? "TLS" : "TCP"
      target_group = local.testing_target_group_arn
    } : null
  } : {}
}
