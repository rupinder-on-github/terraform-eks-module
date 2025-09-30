# environments/dev/simple-eks/terragrunt.hcl
# Comprehensive Terragrunt configuration for flexible ELB cluster

# Include root configuration
include "root" {
  path = find_in_parent_folders()
}

# Use the flexible-elb-cluster module
terraform {
  source = "../../../../vpc@0.0.1/examples/flexible-elb-cluster"
}

# All configuration inputs organized by category
inputs = {
  # ========================================
  # AWS Configuration
  # ========================================
  aws_region = "us-east-2"

  # ========================================
  # VPC Inputs
  # ========================================
  # VPC configuration is handled by the module internally
  # vpc_name = "eks-flexible-elb-vpc"
  # vpc_cidr = "10.2.0.0/16"
  # enable_ipv6 = false
  # public_subnet_cidrs = ["10.2.1.0/24", "10.2.2.0/24", "10.2.3.0/24"]
  # private_subnet_cidrs = ["10.2.11.0/24", "10.2.12.0/24", "10.2.13.0/24"]

  # ========================================
  # EKS Inputs
  # ========================================
  # EKS cluster configuration is handled by the module internally
  # cluster_name = "flexible-elb-cluster"
  # cluster_version = "1.28"
  # enable_ipv6 = false
  # instance_types = ["t3.small"]
  # desired_size = 4
  # ami_type = "BOTTLEROCKET_x86_64"

  # ========================================
  # Bastion Host Inputs
  # ========================================
  bastion_public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQDXB3hc3jBIqt5/+oNhfEXgIXbscbmHhA8yDX1oHGZgD/rGXYFtC4JbWryLq2cX8CEXLxeIKIzeGo8Q5lU2giIqmERxHxi77b2TQ2SY6+yoxQ5zrhATG5aaPX583RgmIbll/5rDxY3RJ5Cm2sL4vUaRUwc0LnJtTxaxfKt4gwpeIrrqoiaMdxs5jQwEFlQYDc6adDLOde1yzFSiIUMEAKpWXsH2GxnVgtNrHmpF75JTkH7hQmADjZXLAk+lEsCm+0mdb+pSzEnJqZ1SC90XGHV+S2v+jGuYDyKHMMaZ1Je2M7wX/rk8L2Pbakl3Kjw4eJYgi+5j3ypfvYyzoK2egy3H rupindersingh@XE-USA-IT-00108"

  # ========================================
  # Load Balancer Approach Inputs
  # ========================================
  use_nodeport_approach     = false  # Use new direct ingress approach
  enable_ingress_nginx      = false  # Install manually via ArgoCD
  create_existing_style_alb = true   # Create ALB for testing both approaches
  existing_nodeport         = 30443  # NodePort for existing setup

  # ========================================
  # Network Load Balancer Inputs
  # ========================================
  create_nlb                              = false  # Disable NLB creation by default
  import_existing_nlb                     = false  # Import existing NLB if needed
  existing_nlb_name                       = ""     # Name of existing NLB
  nlb_internal                            = false  # Public NLB
  nlb_enable_deletion_protection          = true   # Protect from accidental deletion
  nlb_enable_cross_zone_load_balancing    = true   # Enable cross-zone balancing

  # ========================================
  # Migration Strategy Inputs
  # ========================================
  migration_active_target     = "ipv4"    # Active target group (ipv4 or ipv6)
  enable_canary_testing       = false     # Enable canary testing
  enable_migration_testing    = false     # Enable migration testing
  alternative_https_port      = 8443      # Alternative HTTPS port for testing

  # ========================================
  # TLS Termination Inputs
  # ========================================
  migration_tls_mode          = "nlb"     # TLS termination at NLB or ingress
  ssl_certificate_arn         = ""        # SSL certificate ARN for NLB
  ssl_policy                  = "ELBSecurityPolicy-TLS-1-2-2017-01"  # SSL policy
  canary_port                 = 8443      # Canary testing port

  # ========================================
  # Target Group Health Check Inputs
  # ========================================
  target_group_deregistration_delay = 300        # Deregistration delay (seconds)
  health_check_path                 = "/healthz" # Health check path

  # ========================================
  # Existing Cluster Integration Inputs
  # ========================================
  attach_existing_cluster_nodes = false  # Attach existing cluster nodes
  existing_cluster_name         = ""     # Name of existing cluster

  # ========================================
  # DNS Configuration Inputs
  # ========================================
  create_route53_record = false      # Create Route53 DNS record
  route53_zone_id       = ""         # Route53 hosted zone ID
  domain_name           = ""         # Domain name (e.g., xyz.local)

  # ========================================
  # Testing and Sample Apps Inputs
  # ========================================
  enable_sample_app  = false  # Deploy sample Nginx app
  enable_nlb_testing = false  # Enable NLB testing with mock backends

  # ========================================
  # SSL Testing Inputs (Sensitive)
  # ========================================
  test_ssl_cert_pem = ""  # Self-signed SSL certificate for testing
  test_ssl_key_pem  = ""  # SSL private key for testing
}
