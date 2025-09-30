#!/bin/bash
# migration-script.sh
# Zero-downtime migration from IPv4 instance-based to IPv6 IP-based EKS cluster

set -e

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}\")\" && pwd)"
CLUSTER_NAME="flexible-elb-cluster"
AWS_REGION="us-east-2"
DOMAIN_NAME="${DOMAIN_NAME:-xyz.local}"
EXISTING_CLUSTER_NAME="${EXISTING_CLUSTER_NAME:-existing-cluster}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check required tools
    local tools=("terraform" "aws" "kubectl" "dig")
    for tool in "${tools[@]}"; do
        if ! command -v "$tool" &> /dev/null; then
            log_error "$tool is not installed"
            exit 1
        fi
    done
    
    # Check AWS credentials
    if ! aws sts get-caller-identity &> /dev/null; then
        log_error "AWS credentials not configured"
        exit 1
    fi
    
    log_success "Prerequisites check passed"
}

# Phase 1: Deploy IPv6 cluster alongside existing IPv4 cluster
deploy_ipv6_cluster() {
    log_info "Phase 1: Deploying IPv6 cluster..."
    
    cd "$SCRIPT_DIR"
    
    # Deploy with IPv6 enabled and NLB creation
    terraform apply \
        -var="enable_ipv6=true" \
        -var="create_nlb=true" \
        -var="attach_existing_cluster_nodes=true" \
        -var="existing_cluster_name=$EXISTING_CLUSTER_NAME" \
        -var="migration_active_target=ipv4" \
        -var="enable_canary_testing=true" \
        -var="create_route53_record=true" \
        -var="domain_name=$DOMAIN_NAME" \
        -auto-approve
    
    log_success "IPv6 cluster deployed successfully"
}

# Phase 2: Configure AWS Load Balancer Controller in new cluster
setup_load_balancer_controller() {
    log_info "Phase 2: Setting up AWS Load Balancer Controller..."
    
    # Get bastion IP
    local bastion_ip=$(terraform output -raw bastion_public_ip)
    
    # SSH to bastion and install AWS Load Balancer Controller
    ssh -i ~/.ssh/flexible-elb-bastion-key ec2-user@"$bastion_ip" << 'EOF'
        # Configure kubectl
        aws eks update-kubeconfig --region us-east-2 --name flexible-elb-cluster
        
        # Install AWS Load Balancer Controller
        curl -o iam-policy.json https://raw.githubusercontent.com/kubernetes-sigs/aws-load-balancer-controller/v2.8.1/docs/install/iam_policy.json
        
        # Create service account
        eksctl create iamserviceaccount \
            --cluster=flexible-elb-cluster \
            --namespace=kube-system \
            --name=aws-load-balancer-controller \
            --attach-policy-arn=arn:aws:iam::$(aws sts get-caller-identity --query Account --output text):policy/AWSLoadBalancerControllerIAMPolicy \
            --override-existing-serviceaccounts \
            --approve
        
        # Install via Helm
        helm repo add eks https://aws.github.io/eks-charts
        helm repo update
        
        helm install aws-load-balancer-controller eks/aws-load-balancer-controller \
            --namespace kube-system \
            --set clusterName=flexible-elb-cluster \
            --set serviceAccount.create=false \
            --set serviceAccount.name=aws-load-balancer-controller
EOF
    
    log_success "AWS Load Balancer Controller installed"
}

# Phase 3: Deploy test application with ingress
deploy_test_application() {
    log_info "Phase 3: Deploying test application..."
    
    local bastion_ip=$(terraform output -raw bastion_public_ip)
    
    # Create test application and ingress
    ssh -i ~/.ssh/flexible-elb-bastion-key ec2-user@"$bastion_ip" << 'EOF'
        # Create test application
        kubectl create deployment test-app --image=nginx:alpine
        kubectl expose deployment test-app --port=80 --target-port=80
        
        # Create ingress with IP target type
        cat << 'INGRESS_EOF' | kubectl apply -f -
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: test-app-ingress
  annotations:
    kubernetes.io/ingress.class: alb
    alb.ingress.kubernetes.io/scheme: internet-facing
    alb.ingress.kubernetes.io/target-type: ip
    alb.ingress.kubernetes.io/target-group-attributes: deregistration_delay.timeout_seconds=30
    alb.ingress.kubernetes.io/healthcheck-path: /
spec:
  rules:
  - host: xyz.local
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: test-app
            port:
              number: 80
INGRESS_EOF
        
        # Wait for ingress to be ready
        kubectl wait --for=condition=ready ingress/test-app-ingress --timeout=300s
        
        # Get target group ARN
        kubectl get ingress test-app-ingress -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
EOF
    
    log_success "Test application deployed"
}

# Phase 4: Health checks and validation
validate_clusters() {
    log_info "Phase 4: Validating cluster health..."
    
    # Check IPv4 cluster (existing)
    log_info "Checking existing IPv4 cluster..."
    if aws eks describe-cluster --region "$AWS_REGION" --name "$EXISTING_CLUSTER_NAME" --query 'cluster.status' --output text | grep -q "ACTIVE"; then
        log_success "IPv4 cluster is healthy"
    else
        log_error "IPv4 cluster is not healthy"
        exit 1
    fi
    
    # Check IPv6 cluster (new)
    log_info "Checking new IPv6 cluster..."
    if aws eks describe-cluster --region "$AWS_REGION" --name "$CLUSTER_NAME" --query 'cluster.status' --output text | grep -q "ACTIVE"; then
        log_success "IPv6 cluster is healthy"
    else
        log_error "IPv6 cluster is not healthy"
        exit 1
    fi
    
    # Test canary endpoint
    local nlb_dns=$(terraform output -raw nlb_dns_name)
    log_info "Testing canary endpoint: $nlb_dns:8443"
    
    if curl -s --connect-timeout 10 "$nlb_dns:8443" > /dev/null; then
        log_success "Canary endpoint is responding"
    else
        log_warning "Canary endpoint not responding (this might be expected if app isn't deployed yet)"
    fi
}

# Phase 5: Traffic migration with weighted routing
migrate_traffic() {
    log_info "Phase 5: Starting traffic migration..."
    
    local confirmation
    read -p "Are you ready to start migrating traffic to IPv6 cluster? (y/N): " confirmation
    
    if [[ ! "$confirmation" =~ ^[Yy]$ ]]; then
        log_warning "Migration cancelled by user"
        return 0
    fi
    
    # Step 1: Switch to IPv6 target group
    log_info "Switching primary traffic to IPv6 cluster..."
    terraform apply \
        -var="migration_active_target=ipv6" \
        -auto-approve
    
    # Wait for DNS propagation
    log_info "Waiting for DNS propagation (60 seconds)..."
    sleep 60
    
    # Step 2: Validate traffic is flowing to IPv6
    log_info "Validating traffic flow..."
    if curl -s --connect-timeout 10 -H "Host: $DOMAIN_NAME" "$(terraform output -raw nlb_dns_name)" > /dev/null; then
        log_success "Traffic successfully migrated to IPv6 cluster"
    else
        log_error "Traffic migration failed - rolling back"
        rollback_migration
        exit 1
    fi
    
    # Step 3: Monitor for specified duration
    local monitor_duration=300  # 5 minutes
    log_info "Monitoring migration for $monitor_duration seconds..."
    
    local start_time=$(date +%s)
    while [ $(($(date +%s) - start_time)) -lt $monitor_duration ]; do
        if ! curl -s --connect-timeout 5 -H "Host: $DOMAIN_NAME" "$(terraform output -raw nlb_dns_name)" > /dev/null; then
            log_error "Health check failed during monitoring - rolling back"
            rollback_migration
            exit 1
        fi
        sleep 30
    done
    
    log_success "Migration monitoring completed successfully"
}

# Rollback function
rollback_migration() {
    log_warning "Rolling back migration..."
    
    terraform apply \
        -var="migration_active_target=ipv4" \
        -auto-approve
    
    log_info "Rollback completed - traffic restored to IPv4 cluster"
}

# Phase 6: Cleanup old resources (optional)
cleanup_old_resources() {
    log_info "Phase 6: Cleanup old resources..."
    
    local confirmation
    read -p "Migration successful! Do you want to cleanup old IPv4 resources? (y/N): " confirmation
    
    if [[ "$confirmation" =~ ^[Yy]$ ]]; then
        # Disable canary testing
        terraform apply \
            -var="enable_canary_testing=false" \
            -var="attach_existing_cluster_nodes=false" \
            -auto-approve
        
        log_success "Old resources cleaned up"
    else
        log_info "Keeping old resources for rollback capability"
    fi
}

# Main execution
main() {
    log_info "Starting zero-downtime migration from IPv4 to IPv6 EKS cluster"
    log_info "=========================================================="
    
    case "${1:-all}" in
        "prerequisites")
            check_prerequisites
            ;;
        "deploy")
            check_prerequisites
            deploy_ipv6_cluster
            ;;
        "setup-lb")
            setup_load_balancer_controller
            ;;
        "deploy-app")
            deploy_test_application
            ;;
        "validate")
            validate_clusters
            ;;
        "migrate")
            migrate_traffic
            ;;
        "cleanup")
            cleanup_old_resources
            ;;
        "rollback")
            rollback_migration
            ;;
        "all")
            check_prerequisites
            deploy_ipv6_cluster
            setup_load_balancer_controller
            deploy_test_application
            validate_clusters
            migrate_traffic
            cleanup_old_resources
            ;;
        *)
            echo "Usage: $0 {prerequisites|deploy|setup-lb|deploy-app|validate|migrate|cleanup|rollback|all}"
            echo ""
            echo "Phases:"
            echo "  prerequisites - Check required tools and credentials"
            echo "  deploy       - Deploy IPv6 cluster alongside existing IPv4"
            echo "  setup-lb     - Install AWS Load Balancer Controller"
            echo "  deploy-app   - Deploy test application with ingress"
            echo "  validate     - Validate both clusters are healthy"
            echo "  migrate      - Migrate traffic to IPv6 cluster"
            echo "  cleanup      - Remove old IPv4 resources"
            echo "  rollback     - Rollback to IPv4 cluster"
            echo "  all          - Run complete migration process"
            exit 1
            ;;
    esac
    
    log_success "Phase completed successfully!"
}

# Execute main function with all arguments
main "$@"
