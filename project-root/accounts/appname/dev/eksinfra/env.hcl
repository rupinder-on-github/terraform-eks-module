# Environment Configuration for dev/eksinfra
# Based on flexible-elb-cluster structure

locals {
  # AWS Configuration
  aws_region = "us-east-2"

  # Project Configuration
  project_name = "appname"
  environment  = "dev"

  # VPC Configuration - IPv6 enabled
  vpc_name = "eks-flexible-elb-vpc-ipv6"
  vpc_cidr = "10.2.0.0/16"
  public_subnet_cidrs  = ["10.2.1.0/24", "10.2.2.0/24", "10.2.3.0/24"]
  private_subnet_cidrs = ["10.2.11.0/24", "10.2.12.0/24", "10.2.13.0/24"]
  enable_nat_gateway = true
  single_nat_gateway = true
  enable_flow_logs = false
  
  # IPv6 Configuration
  enable_ipv6 = true
  ipv6_cidr_block = "2001:db8::/56"
  public_subnet_ipv6_cidrs  = ["2001:db8::/64", "2001:db8:1::/64", "2001:db8:2::/64"]
  private_subnet_ipv6_cidrs = ["2001:db8:10::/64", "2001:db8:11::/64", "2001:db8:12::/64"]

  # EKS Configuration
  cluster_name = "flexible-elb-cluster-ipv6"
  cluster_version = "1.28"

  # IPv6 Configuration for EKS
  service_ipv4_cidr = "172.20.0.0/16"  # Required even with IPv6
  service_ipv6_cidr = "fd00:10:100::/108"  # IPv6 service CIDR

  # Security Groups
  create_cluster_security_group = true
  create_node_security_group = true
  enable_default_security_group_rules = true

  # Additional security group rules for flexible access
  cluster_security_group_additional_rules = {
    ingress_bastion_https = {
      description = "HTTPS access from bastion"
      type        = "ingress"
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = ["10.2.0.0/16"]
    }
  }

  node_security_group_additional_rules = {
    # NodePort range for existing approach
    ingress_nodeport_range = {
      description = "NodePort range for services"
      type        = "ingress"
      from_port   = 30000
      to_port     = 32767
      protocol    = "tcp"
      cidr_blocks = ["10.2.0.0/16"]  # Allow from VPC (ALB subnets)
    }
    # Specific port for your existing setup
    ingress_nodeport_30443 = {
      description = "NodePort 30443 for existing ingress"
      type        = "ingress"
      from_port   = 30443
      to_port     = 30443
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]  # Allow from ALB
    }
  }

  # Access Configuration - Private with bastion access
  enable_public_access = false
  enable_private_access = true
  public_access_cidrs = []

  # IAM Configuration
  create_cluster_iam_role = true
  create_node_iam_resources = true

  # Logging
  enable_cluster_logging = true
  cluster_log_types = ["api", "audit"]
  log_retention_days = 7

  # Encryption
  enable_encryption = true
  kms_key_deletion_window = 7

  # IRSA
  enable_irsa = true
  enable_cluster_creator_admin_permissions = true

  # Access entries for EKS cluster
  access_entries = {}

  # EKS Node Group Configuration
  eks_managed_node_groups = {
    main_nodes = {
      instance_types = ["t3.small"]
      capacity_type  = "ON_DEMAND"
      min_size       = 1
      max_size       = 4
      desired_size   = 1
      ami_type       = "BOTTLEROCKET_x86_64"
      disk_size      = 20
      labels = {
        Environment = "test"
        NodeGroup   = "main-nodes"
        Purpose     = "load-balancer-testing"
      }
      tags = {}
      remote_access = null
      use_custom_launch_template = false
      launch_template = null
      max_unavailable_percentage = 25
    }
  }

  # EKS Fargate Configuration
  fargate_profiles = {}
  enable_windows_support = false

  # Addons - Essential + Load Balancer
  cluster_addons = {
    coredns = {
      enabled     = true
      most_recent = true
    }
    kube-proxy = {
      enabled     = true
      most_recent = true
    }
    vpc-cni = {
      enabled     = true
      most_recent = true
    }
        # AWS Load Balancer Controller for IPv6 support
        # Note: aws-load-balancer-controller add-on not available for K8s 1.28
        # aws-load-balancer-controller = {
        #   enabled     = true
        #   most_recent = true
        # }
        # EFS CSI driver for shared storage
        # Note: aws-efs-csi-driver add-on causing timeout issues
        # aws-efs-csi-driver = {
        #   enabled     = true
        #   most_recent = true
        # }
  }

  # Bastion Configuration
  bastion_public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQDXB3hc3jBIqt5/+oNhfEXgIXbscbmHhA8yDX1oHGZgD/rGXYFtC4JbWryLq2cX8CEXLxeIKIzeGo8Q5lU2giIqmERxHxi77b2TQ2SY6+yoxQ5zrhATG5aaPX583RgmIbll/5rDxY3RJ5Cm2sL4vUaRUwc0LnJtTxaxfKt4gwpeIrrqoiaMdxs5jQwEFlQYDc6adDLOde1yzFSiIUMEAKpWXsH2GxnVgtNrHmpF75JTkH7hQmADjZXLAk+lEsCm+0mdb+pSzEnJqZ1SC90XGHV+S2v+jGuYDyKHMMaZ1Je2M7wX/rk8L2Pbakl3Kjw4eJYgi+5j3ypfvYyzoK2egy3H rupindersingh@XE-USA-IT-00108"
  bastion_instance_type = "t3.micro"

  # Load Balancer Configuration - IPv6 enabled
  use_nodeport_approach = false
  enable_ingress_nginx = true
  create_existing_style_alb = true
  existing_nodeport = 30443
  health_check_path = "/healthz"
  
  # Enable load balancer controller
  enable_alb_controller = true
  enable_nlb_controller = true

  # NLB Configuration - IPv6 enabled
  create_nlb = true
  import_existing_nlb = false
  existing_nlb_name = ""
  nlb_internal = false
  nlb_enable_deletion_protection = true
  nlb_enable_cross_zone_load_balancing = true
  target_group_deregistration_delay = 300
  
  # IPv6 Load Balancer Configuration
  nlb_ip_address_type = "dualstack"  # dualstack for IPv4+IPv6
  nlb_enable_ipv6 = true

  # Migration Configuration - IPv6
  migration_active_target = "ipv6"
  enable_canary_testing = true
  enable_migration_testing = true
  alternative_https_port = 8443
  canary_port = 8443
  migration_tls_mode = "nlb"
  ssl_certificate_arn = ""
  ssl_policy = "ELBSecurityPolicy-TLS-1-2-2017-01"

  # Common Tags
  common_tags = {
    Environment = "test"
    Project     = "eks-flexible-elb"
    ManagedBy   = "terragrunt"
  }
}