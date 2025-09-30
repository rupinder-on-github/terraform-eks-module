# examples/flexible-elb-cluster/main.tf
# Flexible ELB setup supporting both ingress approaches

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.0"
    }
  }
  required_version = ">= 1.0"
}

provider "aws" {
  region = var.aws_region
}

# Data source to get current AWS caller identity
data "aws_caller_identity" "current" {}

# VPC Module - IPv4 for simplicity and cost optimization
module "vpc" {
  source = "../../"

  vpc_name = "eks-flexible-elb-vpc"
  vpc_cidr = "10.2.0.0/16"

  # IPv4 only for cost optimization
  enable_ipv6 = false

  # Subnet configuration
  public_subnet_cidrs  = ["10.2.1.0/24", "10.2.2.0/24", "10.2.3.0/24"]
  private_subnet_cidrs = ["10.2.11.0/24", "10.2.12.0/24", "10.2.13.0/24"]

  # NAT Gateway configuration
  enable_nat_gateway = true
  single_nat_gateway = true  # Cost optimization

  # Disable flow logs for cost savings
  enable_flow_logs         = false
  flow_logs_retention_days = 7

  tags = {
    Environment = "test"
    Project     = "eks-flexible-elb"
    ManagedBy   = "terraform"
  }
}

# EKS Module - IPv4 cluster optimized for load balancer testing
module "eks" {
  source = "../../../eks@0.0.1"

  cluster_name    = "flexible-elb-cluster"
  cluster_version = "1.28"

  # VPC Configuration
  vpc_id             = module.vpc.vpc_id
  subnet_ids         = module.vpc.private_subnet_ids  # Private subnets for control plane
  private_subnet_ids = module.vpc.private_subnet_ids  # Private subnets for nodes

  # IPv4 Configuration
  enable_ipv6       = false
  service_ipv4_cidr = null

  # Security Groups
  create_cluster_security_group       = true
  create_node_security_group          = true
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
  enable_public_access  = false
  enable_private_access = true
  public_access_cidrs   = []

  # IAM Configuration
  create_cluster_iam_role   = true
  create_node_iam_resources = true

  # Logging
  enable_cluster_logging = true
  cluster_log_types      = ["api", "audit"]
  log_retention_days     = 7

  # Encryption
  enable_encryption       = true
  kms_key_deletion_window = 7

  # IRSA
  enable_irsa = true
  enable_cluster_creator_admin_permissions = true

  # Access entries for EKS cluster
  access_entries = {
    cluster_creator = {
      principal_arn = data.aws_caller_identity.current.arn
      policy_associations = {
        admin = {
          policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = {
            type = "cluster"
          }
        }
      }
    }
    bastion_host = {
      principal_arn = aws_iam_role.bastion.arn
      policy_associations = {
        admin = {
          policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = {
            type = "cluster"
          }
        }
      }
    }
  }

  # Node Groups - AL2023 for reliability
  eks_managed_node_groups = {
    main_nodes = {
      instance_types = ["t3.small"]  # Higher performance for load balancer testing
      capacity_type  = "ON_DEMAND"
      min_size       = 4
      max_size       = 4
      desired_size   = 4
      ami_type       = "BOTTLEROCKET_x86_64"
      disk_size      = 20

      labels = {
        Environment = "test"
        NodeGroup   = "main-nodes"
        Purpose     = "load-balancer-testing"
      }

      # Disable custom launch template to avoid issues
      use_custom_launch_template = false
      remote_access = {}
    }
  }

  # Addons - Essential only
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
    aws-ebs-csi-driver = {
      enabled     = true
      most_recent = true
    }
  }

  # Windows support - disabled
  enable_windows_support = false

  tags = {
    Environment = "test"
    Project     = "eks-flexible-elb"
    ManagedBy   = "terraform"
  }
}

# EKS Blueprints Addons - Only AWS Load Balancer Controller enabled
module "eks_blueprints_addons" {
  source = "aws-ia/eks-blueprints-addons/aws"
  version = "~> 1.0"

  cluster_name      = module.eks.cluster_name
  cluster_endpoint  = module.eks.cluster_endpoint
  cluster_version   = module.eks.cluster_version
  oidc_provider_arn = module.eks.oidc_provider_arn

  # Enable AWS Load Balancer Controller for both approaches
  # Disabled for private cluster - install manually via bastion
  enable_aws_load_balancer_controller = false
  aws_load_balancer_controller = {
    chart_version = "1.8.1"  # Latest stable version
    set = [
      {
        name  = "vpcId"
        value = module.vpc.vpc_id
      },
      {
        name  = "region"
        value = var.aws_region
      },
      {
        name  = "clusterName"
        value = module.eks.cluster_name
      }
    ]
  }

  # Enable Ingress Nginx for testing (disabled by default)
  enable_ingress_nginx = var.enable_ingress_nginx
  
  # Simplified ingress_nginx configuration to avoid conditional type issues
  ingress_nginx = {
    chart_version = var.enable_ingress_nginx ? "4.11.2" : null
    values = var.enable_ingress_nginx ? [
      yamlencode({
        controller = {
          service = {
            type = var.use_nodeport_approach ? "NodePort" : "LoadBalancer"
            nodePorts = var.use_nodeport_approach ? {
              https = 30443
            } : {}
            annotations = var.use_nodeport_approach ? {} : {
              "service.beta.kubernetes.io/aws-load-balancer-type" = "nlb"
              "service.beta.kubernetes.io/aws-load-balancer-backend-protocol" = "tcp"
            }
          }
          nodeSelector = {
            "kubernetes.io/os" = "linux"
          }
          resources = {
            requests = {
              cpu    = "100m"
              memory = "128Mi"
            }
            limits = {
              cpu    = "200m"
              memory = "256Mi"
            }
          }
        }
      })
    ] : []
  }

  # Disable all other addons to avoid conflicts with existing setup
  enable_argocd                              = false
  enable_argo_events                         = false
  enable_argo_rollouts                       = false
  enable_argo_workflows                      = false
  enable_aws_cloudwatch_metrics             = false
  enable_aws_efs_csi_driver                  = false
  enable_aws_for_fluentbit                   = false
  enable_aws_fsx_csi_driver                  = false
  enable_aws_gateway_api_controller          = false
  enable_aws_node_termination_handler        = false
  enable_aws_privateca_issuer                = false
  enable_bottlerocket_update_operator        = false
  enable_cert_manager                        = false
  enable_cluster_autoscaler                  = false
  enable_cluster_proportional_autoscaler     = false
  enable_external_dns                        = false
  enable_external_secrets                    = false
  enable_fargate_fluentbit                   = false
  enable_gatekeeper                          = false
  enable_karpenter                           = false
  enable_kube_prometheus_stack               = false
  enable_metrics_server                      = false
  enable_secrets_store_csi_driver            = false
  enable_secrets_store_csi_driver_provider_aws = false
  enable_velero                              = false
  enable_vpa                                 = false

  tags = {
    Environment = "test"
    Project     = "eks-flexible-elb"
    ManagedBy   = "terraform"
  }
}

# Kubernetes and Helm providers configuration
provider "kubernetes" {
  host                   = module.eks.cluster_endpoint
  cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority_data)
  
  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args        = ["eks", "get-token", "--cluster-name", module.eks.cluster_name, "--region", var.aws_region]
  }
}

provider "helm" {
  kubernetes {
    host                   = module.eks.cluster_endpoint
    cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority_data)
    
    exec {
      api_version = "client.authentication.k8s.io/v1beta1"
      command     = "aws"
      args        = ["eks", "get-token", "--cluster-name", module.eks.cluster_name, "--region", var.aws_region]
    }
  }
}
