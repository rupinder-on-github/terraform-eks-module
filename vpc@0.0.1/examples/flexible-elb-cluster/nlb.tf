# nlb.tf
# Network Load Balancer for zero-downtime migration between IPv4 and IPv6 clusters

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
  
  name               = "${var.cluster_name}-nlb"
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
  
  tags = merge(local.common_tags, {
    Name = "${var.cluster_name}-nlb"
    Type = "network-load-balancer"
    Migration = "blue-green-ready"
  })
}

# Target Group for existing IPv4 cluster (instance-based, HTTP backend)
resource "aws_lb_target_group" "ipv4_instance_http" {
  count = var.create_nlb ? 1 : 0
  
  name        = "${var.cluster_name}-ipv4-http-tg"
  port        = var.existing_nodeport  # NodePort for HTTP traffic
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
  
  tags = merge(local.common_tags, {
    Name = "${var.cluster_name}-ipv4-http-tg"
    TargetType = "instance"
    ClusterType = "ipv4"
    Migration = "existing"
    TLSTermination = "nlb"
  })
}

# Target Group for new IPv6 cluster (IP-based, HTTPS backend)
resource "aws_lb_target_group" "ipv6_ip_https" {
  count = var.create_nlb ? 1 : 0
  
  name        = "${var.cluster_name}-ipv6-https-tg"
  port        = 443  # HTTPS directly to ingress pods
  protocol    = "TCP"
  vpc_id      = var.vpc_id
  target_type = "ip"
  
  # IPv6 support
  ip_address_type = var.enable_ipv6 ? "ipv6" : "ipv4"
  
  # Health check for HTTPS backend (TCP health check since it's end-to-end TLS)
  health_check {
    enabled             = true
    healthy_threshold   = 2
    interval            = 30
    port                = "traffic-port"
    protocol            = "TCP"  # TCP health check for HTTPS
    timeout             = 10
    unhealthy_threshold = 2
  }
  
  # Faster deregistration for IP targets
  deregistration_delay = 30
  
  tags = merge(local.common_tags, {
    Name = "${var.cluster_name}-ipv6-https-tg"
    TargetType = "ip"
    ClusterType = "ipv6"
    Migration = "new"
    TLSTermination = "ingress"
  })
}

# Target Group for migration testing (HTTP on different port)
resource "aws_lb_target_group" "migration_test" {
  count = var.create_nlb && var.enable_migration_testing ? 1 : 0
  
  name        = "${var.cluster_name}-migration-test-tg"
  port        = 80  # HTTP for testing
  protocol    = "TCP"
  vpc_id      = var.vpc_id
  target_type = "ip"
  
  # Health check for HTTP testing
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
  
  deregistration_delay = 30
  
  tags = merge(local.common_tags, {
    Name = "${var.cluster_name}-migration-test-tg"
    TargetType = "ip"
    Purpose = "migration-testing"
  })
}

# Primary HTTPS listener (port 443) - switches between TLS termination modes
resource "aws_lb_listener" "https_primary" {
  count = var.create_nlb ? 1 : 0
  
  load_balancer_arn = aws_lb.main_nlb[0].arn
  port              = "443"
  protocol          = var.migration_tls_mode == "nlb" ? "TLS" : "TCP"
  
  # SSL certificate for NLB TLS termination (only when terminating at NLB)
  certificate_arn = var.migration_tls_mode == "nlb" ? var.ssl_certificate_arn : null
  ssl_policy      = var.migration_tls_mode == "nlb" ? var.ssl_policy : null

  # Route based on migration state and TLS termination mode
  default_action {
    type             = "forward"
    target_group_arn = local.active_target_group_arn
  }
  
  tags = merge(local.common_tags, {
    Name = "${var.cluster_name}-https-primary"
    Port = "443"
    Protocol = var.migration_tls_mode == "nlb" ? "TLS" : "TCP"
    ActiveTarget = var.migration_active_target
    TLSMode = var.migration_tls_mode
  })
}

# HTTP listener (port 80) for testing and health checks
resource "aws_lb_listener" "http_testing" {
  count = var.create_nlb && var.enable_migration_testing ? 1 : 0
  
  load_balancer_arn = aws_lb.main_nlb[0].arn
  port              = "80"
  protocol          = "TCP"

  # Routes to migration testing target group
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.migration_test[0].arn
  }
  
  tags = merge(local.common_tags, {
    Name = "${var.cluster_name}-http-testing"
    Port = "80"
    Purpose = "migration-testing"
  })
}

# Alternative HTTPS port for parallel testing during migration
resource "aws_lb_listener" "https_alternative" {
  count = var.create_nlb && var.enable_migration_testing ? 1 : 0
  
  load_balancer_arn = aws_lb.main_nlb[0].arn
  port              = var.alternative_https_port
  protocol          = "TCP"  # Always TCP for ingress TLS termination

  # Routes to the non-active target group for testing
  default_action {
    type             = "forward"
    target_group_arn = local.testing_target_group_arn
  }
  
  tags = merge(local.common_tags, {
    Name = "${var.cluster_name}-https-alternative"
    Port = tostring(var.alternative_https_port)
    Purpose = "migration-testing"
    TLSMode = "ingress"
  })
}

# Auto-attach existing IPv4 cluster nodes to instance target group
data "aws_autoscaling_groups" "existing_cluster" {
  count = var.attach_existing_cluster_nodes ? 1 : 0
  
  filter {
    name   = "tag:kubernetes.io/cluster/${var.existing_cluster_name}"
    values = ["owned"]
  }
}

resource "aws_autoscaling_attachment" "existing_cluster" {
  count = var.attach_existing_cluster_nodes && var.create_nlb && length(data.aws_autoscaling_groups.existing_cluster) > 0 && length(data.aws_autoscaling_groups.existing_cluster[0].names) > 0 ? length(data.aws_autoscaling_groups.existing_cluster[0].names) : 0
  
  autoscaling_group_name = data.aws_autoscaling_groups.existing_cluster[0].names[count.index]
  lb_target_group_arn    = aws_lb_target_group.ipv4_instance_http[0].arn
}

# Route53 record for domain mapping
resource "aws_route53_record" "main" {
  count = var.create_route53_record ? 1 : 0
  
  zone_id = var.route53_zone_id
  name    = var.domain_name
  type    = "A"

  alias {
    name                   = local.nlb_dns_name
    zone_id                = local.nlb_zone_id
    evaluate_target_health = true
  }
  
  tags = merge(local.common_tags, {
    Name = "${var.domain_name}-A-record"
    Type = "IPv4"
  })
}

# IPv6 AAAA record (when IPv6 is enabled)
resource "aws_route53_record" "main_ipv6" {
  count = var.create_route53_record && var.enable_ipv6 ? 1 : 0
  
  zone_id = var.route53_zone_id
  name    = var.domain_name
  type    = "AAAA"

  alias {
    name                   = local.nlb_dns_name
    zone_id                = local.nlb_zone_id
    evaluate_target_health = true
  }
  
  tags = merge(local.common_tags, {
    Name = "${var.domain_name}-AAAA-record"
    Type = "IPv6"
  })
}
