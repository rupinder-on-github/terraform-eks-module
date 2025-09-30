# NLB Module - Network Load Balancer for zero-downtime migration
# Based on flexible-elb-cluster structure

terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# Local values for target group selection
locals {
  # Determine active target group based on migration state and TLS mode
  active_target_group_arn = (
    var.migration_active_target == "ipv4" ? 
    aws_lb_target_group.ipv4_instance_http[0].arn : 
    aws_lb_target_group.ipv6_ip_https[0].arn
  )
  
  # Determine testing target group (opposite of active)
  testing_target_group_arn = (
    var.migration_active_target == "ipv4" ? 
    aws_lb_target_group.ipv6_ip_https[0].arn : 
    aws_lb_target_group.ipv4_instance_http[0].arn
  )
  
  # NLB DNS name (existing or new)
  nlb_dns_name = var.import_existing_nlb ? data.aws_lb.existing_nlb[0].dns_name : aws_lb.main_nlb[0].dns_name
  nlb_zone_id  = var.import_existing_nlb ? data.aws_lb.existing_nlb[0].zone_id : aws_lb.main_nlb[0].zone_id
}

# Data source to import existing NLB (if exists)
data "aws_lb" "existing_nlb" {
  count = var.import_existing_nlb ? 1 : 0
  name  = var.existing_nlb_name
}

# Network Load Balancer (create new or use existing)
resource "aws_lb" "main_nlb" {
  count = var.create_nlb ? 1 : 0
  
  name               = "${var.name_prefix}-nlb"
  internal           = var.nlb_internal
  load_balancer_type = "network"
  
  # Dual-stack support for IPv4/IPv6
  ip_address_type = var.enable_ipv6 ? "dualstack" : "ipv4"
  
  # Use public subnets for internet-facing, private for internal
  subnets = var.nlb_internal ? var.private_subnet_ids : var.public_subnet_ids
  
  # Enable deletion protection in production
  enable_deletion_protection = var.nlb_enable_deletion_protection
  
  # Cross-zone load balancing for better distribution
  enable_cross_zone_load_balancing = var.nlb_enable_cross_zone_load_balancing
  
  tags = merge(var.tags, {
    Name = "${var.name_prefix}-nlb"
    Type = "network-load-balancer"
    Migration = "blue-green-ready"
  })
}

# Target Group for existing IPv4 cluster (instance-based, HTTP backend)
resource "aws_lb_target_group" "ipv4_instance_http" {
  count = var.create_nlb ? 1 : 0
  
  name        = "${var.name_prefix}-ipv4-http-tg"
  port        = var.existing_nodeport
  protocol    = "TCP"
  vpc_id      = var.vpc_id
  target_type = "instance"
  
  # Health check for HTTP backend
  health_check {
    enabled             = true
    healthy_threshold   = 2
    interval            = 30
    matcher             = "200"
    path                = var.health_check_path
    port                = "traffic-port"
    protocol            = "HTTP"
    timeout             = 10
    unhealthy_threshold = 2
  }
  
  # Deregistration delay for graceful shutdown
  deregistration_delay = var.target_group_deregistration_delay
  
  tags = merge(var.tags, {
    Name = "${var.name_prefix}-ipv4-http-tg"
    TargetType = "instance"
    ClusterType = "ipv4"
    Migration = "existing"
    TLSTermination = "nlb"
  })
}

# Target Group for new IPv6 cluster (IP-based, HTTPS backend)
resource "aws_lb_target_group" "ipv6_ip_https" {
  count = var.create_nlb ? 1 : 0
  
  name        = "${var.name_prefix}-ipv6-https-tg"
  port        = 443
  protocol    = "TCP"
  vpc_id      = var.vpc_id
  target_type = "ip"
  
  # Health check for HTTPS backend
  health_check {
    enabled             = true
    healthy_threshold   = 2
    interval            = 30
    matcher             = "200"
    path                = var.health_check_path
    port                = "traffic-port"
    protocol            = "HTTPS"
    timeout             = 10
    unhealthy_threshold = 2
  }
  
  # Deregistration delay for graceful shutdown
  deregistration_delay = var.target_group_deregistration_delay
  
  tags = merge(var.tags, {
    Name = "${var.name_prefix}-ipv6-https-tg"
    TargetType = "ip"
    ClusterType = "ipv6"
    Migration = "new"
    TLSTermination = "ingress"
  })
}

# Primary HTTPS Listener (443) - Active Target
resource "aws_lb_listener" "https_primary" {
  count = var.create_nlb ? 1 : 0
  
  load_balancer_arn = aws_lb.main_nlb[0].arn
  port              = "443"
  protocol          = "TCP"
  
  default_action {
    type             = "forward"
    target_group_arn = local.active_target_group_arn
  }
  
  tags = merge(var.tags, {
    Name = "${var.name_prefix}-https-primary"
    Migration = "active"
    Target = var.migration_active_target
  })
}

# HTTP Listener (80) - Forward to Target Group
resource "aws_lb_listener" "http_forward" {
  count = var.create_nlb ? 1 : 0
  
  load_balancer_arn = aws_lb.main_nlb[0].arn
  port              = "80"
  protocol          = "TCP"
  
  default_action {
    type             = "forward"
    target_group_arn = local.active_target_group_arn
  }
  
  tags = merge(var.tags, {
    Name = "${var.name_prefix}-http-forward"
  })
}

# Testing Listener (8443) - Testing Target
resource "aws_lb_listener" "https_testing" {
  count = var.create_nlb && var.enable_canary_testing ? 1 : 0
  
  load_balancer_arn = aws_lb.main_nlb[0].arn
  port              = var.canary_port
  protocol          = "TCP"
  
  default_action {
    type             = "forward"
    target_group_arn = local.testing_target_group_arn
  }
  
  tags = merge(var.tags, {
    Name = "${var.name_prefix}-https-testing"
    Migration = "testing"
    Target = var.migration_active_target == "ipv4" ? "ipv6" : "ipv4"
  })
}

# Alternative HTTPS Listener (8443) - Migration Testing
resource "aws_lb_listener" "https_alternative" {
  count = var.create_nlb && var.enable_migration_testing ? 1 : 0
  
  load_balancer_arn = aws_lb.main_nlb[0].arn
  port              = var.alternative_https_port
  protocol          = "TCP"
  
  default_action {
    type             = "forward"
    target_group_arn = local.testing_target_group_arn
  }
  
  tags = merge(var.tags, {
    Name = "${var.name_prefix}-https-alternative"
    Migration = "alternative"
    Target = var.migration_active_target == "ipv4" ? "ipv6" : "ipv4"
  })
}
