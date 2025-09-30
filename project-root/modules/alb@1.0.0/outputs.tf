# ALB Module Outputs
# Based on flexible-elb-cluster structure

output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = aws_lb.main.dns_name
}

output "alb_zone_id" {
  description = "Zone ID of the Application Load Balancer"
  value       = aws_lb.main.zone_id
}

output "alb_arn" {
  description = "ARN of the Application Load Balancer"
  value       = aws_lb.main.arn
}

output "alb_security_group_id" {
  description = "Security group ID of the ALB"
  value       = aws_security_group.alb.id
}

output "existing_approach_info" {
  description = "Information for existing NodePort approach"
  value = var.create_existing_style_alb ? {
    target_group_arn = aws_lb_target_group.existing_nodeport[0].arn
    nodeport         = var.existing_nodeport
    listener_arn     = aws_lb_listener.https_existing[0].arn
    health_check_path = var.health_check_path
    access_url       = "http://${aws_lb.main.dns_name}:443"
  } : null
}

output "new_approach_info" {
  description = "Information for new direct ingress approach"
  value = {
    managed_by = "aws-load-balancer-controller"
    ingress_class = "alb"
    annotations_required = [
      "kubernetes.io/ingress.class=alb",
      "alb.ingress.kubernetes.io/scheme=internet-facing",
      "alb.ingress.kubernetes.io/target-type=ip"
    ]
  }
}
