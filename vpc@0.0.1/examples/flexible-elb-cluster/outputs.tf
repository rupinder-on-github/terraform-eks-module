# outputs.tf
# Outputs for flexible ELB cluster

# Cluster Information
output "cluster_name" {
  description = "Name of the EKS cluster"
  value       = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "Endpoint for EKS control plane"
  value       = module.eks.cluster_endpoint
}

output "cluster_security_group_id" {
  description = "Security group ID attached to the EKS cluster"
  value       = module.eks.cluster_security_group_id
}

output "node_security_group_id" {
  description = "Security group ID attached to the EKS node group"
  value       = module.eks.node_security_group_id
}

# Load Balancer Information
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

# Existing Approach Information
output "existing_approach_info" {
  description = "Information for existing NodePort approach"
  value = var.create_existing_style_alb ? {
    target_group_arn = aws_lb_target_group.existing_nodeport[0].arn
    nodeport         = var.existing_nodeport
    listener_arn     = aws_lb_listener.https_existing[0].arn
    health_check_path = "/healthz"
    access_url       = "http://${aws_lb.main.dns_name}:443"
  } : null
}

# New Approach Information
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

# Bastion Information
output "bastion_public_ip" {
  description = "Public IP address of the bastion host"
  value       = aws_instance.bastion.public_ip
}

output "bastion_ssh_command" {
  description = "SSH command to connect to bastion"
  value       = "ssh -i ~/.ssh/flexible-elb-bastion-key ec2-user@${aws_instance.bastion.public_ip}"
}

# Network Information
output "vpc_id" {
  description = "ID of the VPC"
  value       = module.vpc.vpc_id
}

output "vpc_cidr" {
  description = "CIDR block of the VPC"
  value       = "10.2.0.0/16"  # Static value since it's defined in main.tf
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = module.vpc.private_subnet_ids
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = module.vpc.public_subnet_ids
}

# Setup Instructions
# Network Load Balancer Outputs
output "nlb_dns_name" {
  description = "DNS name of the Network Load Balancer"
  value       = var.create_nlb ? aws_lb.main_nlb[0].dns_name : "NLB not created"
}

output "nlb_zone_id" {
  description = "Zone ID of the Network Load Balancer"
  value       = var.create_nlb ? aws_lb.main_nlb[0].zone_id : "NLB not created"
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
  } : "NLB testing disabled"
}

output "setup_instructions" {
  description = "Instructions for setting up and testing both approaches"
  value = <<-EOT
    ## 🚀 Flexible ELB Cluster Setup Complete!
    
    ### 🔑 Access Cluster:
    ssh -i ~/.ssh/flexible-elb-bastion-key ec2-user@${aws_instance.bastion.public_ip}
    ./setup-kubectl.sh
    
    ### 📊 Current Configuration:
    - Approach: ${var.use_nodeport_approach ? "Existing (NodePort)" : "New (Direct Ingress)"}
    - Ingress Nginx: ${var.enable_ingress_nginx ? "Enabled" : "Disabled (install via ArgoCD)"}
    - Sample App: ${var.enable_sample_app ? "Enabled" : "Disabled"}
    
    ### 🔄 Switch Between Approaches:
    
    #### Existing Approach (NodePort 30443):
    ```
    terraform apply -var="use_nodeport_approach=true" -var="enable_ingress_nginx=true"
    ```
    
    #### New Approach (Direct Ingress):
    ```
    terraform apply -var="use_nodeport_approach=false" -var="enable_ingress_nginx=true"
    ```
    
    ### 🧪 Test Setup:
    ```
    # SSH to bastion
    ssh -i ~/.ssh/flexible-elb-bastion-key ec2-user@${aws_instance.bastion.public_ip}
    
    # Setup kubectl
    ./setup-kubectl.sh
    
    # Test ingress
    ./test-ingress.sh
    
    # Check AWS Load Balancer Controller
    kubectl get pods -n kube-system | grep aws-load-balancer-controller
    ```
    
    ### 📝 ALB Information:
    - DNS: ${aws_lb.main.dns_name}
    - Existing Target Group: ${var.create_existing_style_alb ? aws_lb_target_group.existing_nodeport[0].arn : "Not created"}
    - NodePort: ${var.existing_nodeport}
  EOT
}

# Cost Analysis
output "daily_cost_estimate" {
  description = "Estimated daily cost for this configuration"
  value = {
    message = "Run: ~/bin/infracost breakdown --path=. for detailed cost analysis"
    estimated_daily = "$8-12 USD (depending on usage)"
    components = [
      "EKS Cluster: $2.43/day (FREE first year)",
      "2x t3.small nodes: $2.03/day (FREE tier eligible)", 
      "NAT Gateway: $1.10/day",
      "ALB: $0.55/day",
      "Bastion: $0.25/day"
    ]
  }
}
