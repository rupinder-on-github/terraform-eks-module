# alb.tf
# Application Load Balancer for accessing private EKS cluster

# ALB Security Group
resource "aws_security_group" "alb" {
  name_prefix = "eks-alb-"
  description = "Security group for ALB accessing private EKS cluster"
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

  # IPv6 HTTP ingress
  ingress {
    description      = "HTTP from internet IPv6"
    from_port        = 80
    to_port          = 80
    protocol         = "tcp"
    ipv6_cidr_blocks = ["::/0"]
  }

  # IPv6 HTTPS ingress
  ingress {
    description      = "HTTPS from internet IPv6"
    from_port        = 443
    to_port          = 443
    protocol         = "tcp"
    ipv6_cidr_blocks = ["::/0"]
  }

  # All outbound traffic
  egress {
    description      = "All outbound traffic"
    from_port        = 0
    to_port          = 0
    protocol         = "-1"
    cidr_blocks      = ["0.0.0.0/0"]
    ipv6_cidr_blocks = ["::/0"]
  }

  tags = {
    Name        = "eks-alb-sg"
    Environment = "test"
    Project     = "eks-ipv6-test"
    Purpose     = "alb-access"
  }
}

# Application Load Balancer
resource "aws_lb" "main" {
  name               = "eks-ipv6-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = module.vpc.public_subnet_ids

  # Enable IPv6
  ip_address_type = "dualstack"

  enable_deletion_protection = false

  tags = {
    Name        = "eks-ipv6-alb"
    Environment = "test"
    Project     = "eks-ipv6-test"
    Purpose     = "cluster-access"
  }
}

# Note: ALB is for application workloads, not for K8s API access
# K8s API access will be via private endpoint through VPN/bastion

# ALB Listener for HTTP (simple access for testing)
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type = "fixed-response"

    fixed_response {
      content_type = "text/plain"
      message_body = "EKS Cluster ALB - Use kubectl to access the cluster via private endpoint"
      status_code  = "200"
    }
  }

  tags = {
    Environment = "test"
    Project     = "eks-ipv6-test"
  }
}
