# alb.tf
# Application Load Balancer supporting both ingress approaches

# Security Group for ALB
resource "aws_security_group" "alb" {
  name_prefix = "flexible-elb-alb-"
  description = "Security group for Application Load Balancer"
  vpc_id      = module.vpc.vpc_id

  # HTTP ingress
  ingress {
    description = "HTTP from internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # HTTPS ingress
  ingress {
    description = "HTTPS from internet"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Custom port for existing setup
  ingress {
    description = "Custom port for existing ingress"
    from_port   = var.existing_nodeport
    to_port     = var.existing_nodeport
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # All outbound traffic
  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "flexible-elb-alb-sg"
    Environment = "test"
    Project     = "eks-flexible-elb"
    Purpose     = "load-balancer"
  }
}

# Application Load Balancer
resource "aws_lb" "main" {
  name               = "flexible-elb-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = module.vpc.public_subnet_ids

  enable_deletion_protection = false

  tags = {
    Name        = "flexible-elb-alb"
    Environment = "test"
    Project     = "eks-flexible-elb"
    Purpose     = "ingress-load-balancer"
  }
}

# Target Group for Existing Approach (NodePort 30443)
resource "aws_lb_target_group" "existing_nodeport" {
  count = var.create_existing_style_alb ? 1 : 0
  
  name     = "existing-nodeport-30443"
  port     = var.existing_nodeport
  protocol = "HTTP"
  vpc_id   = module.vpc.vpc_id
  
  target_type = "instance"

  health_check {
    enabled             = true
    healthy_threshold   = 2
    unhealthy_threshold = 2
    timeout             = 5
    interval            = 30
    path                = "/healthz"  # Adjust based on your ingress health check
    matcher             = "200,404"   # 404 is OK if no default backend
    port                = "traffic-port"
    protocol            = "HTTP"
  }

  tags = {
    Name        = "existing-nodeport-30443"
    Environment = "test"
    Project     = "eks-flexible-elb"
    Approach    = "existing-nodeport"
  }
}

# Note: Auto-scaling group attachment for existing approach
# This can be configured manually or via a separate script after deployment
# The target group is ready for manual node registration if needed

# ALB Listener for HTTP (redirects to HTTPS)
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type = "redirect"

    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }

  tags = {
    Name        = "flexible-elb-http-listener"
    Environment = "test"
    Project     = "eks-flexible-elb"
  }
}

# ALB Listener for HTTPS (existing approach)
resource "aws_lb_listener" "https_existing" {
  count = var.create_existing_style_alb ? 1 : 0
  
  load_balancer_arn = aws_lb.main.arn
  port              = "443"
  protocol          = "HTTP"  # Terminate SSL at ingress level

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.existing_nodeport[0].arn
  }

  tags = {
    Name        = "flexible-elb-https-existing"
    Environment = "test"
    Project     = "eks-flexible-elb"
    Approach    = "existing-nodeport"
  }
}

# ALB Listener for New Approach (managed by AWS Load Balancer Controller)
# This will be created automatically by the AWS Load Balancer Controller
# when you create Kubernetes Ingress resources with proper annotations

# Output ALB information for both approaches
output "alb_info" {
  description = "ALB information for both approaches"
  value = {
    alb_dns_name = aws_lb.main.dns_name
    alb_zone_id  = aws_lb.main.zone_id
    alb_arn      = aws_lb.main.arn
    
    existing_approach = var.create_existing_style_alb ? {
      target_group_arn = aws_lb_target_group.existing_nodeport[0].arn
      nodeport         = var.existing_nodeport
      listener_arn     = aws_lb_listener.https_existing[0].arn
    } : null
    
    new_approach = {
      instructions = "Create Kubernetes Ingress with annotations: service.beta.kubernetes.io/aws-load-balancer-type=nlb"
      managed_by   = "aws-load-balancer-controller"
    }
  }
}
