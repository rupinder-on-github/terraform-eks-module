#!/bin/bash
# test-nlb-setup.sh
# Test NLB configuration before installing ingress controller

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLUSTER_NAME="flexible-elb-cluster"
AWS_REGION="us-east-2"
DOMAIN_NAME="${DOMAIN_NAME:-xyz.local}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# Generate self-signed SSL certificate for testing
generate_test_ssl_cert() {
    log_info "Generating self-signed SSL certificate for testing..."
    
    local cert_dir="$SCRIPT_DIR/test-certs"
    mkdir -p "$cert_dir"
    
    # Generate private key
    openssl genrsa -out "$cert_dir/test-key.pem" 2048
    
    # Generate certificate
    openssl req -new -x509 -key "$cert_dir/test-key.pem" -out "$cert_dir/test-cert.pem" -days 365 -subj "/CN=$DOMAIN_NAME"
    
    log_success "SSL certificate generated at $cert_dir/"
    
    # Export as environment variables for Terraform
    export TF_VAR_test_ssl_cert_pem="$(cat "$cert_dir/test-cert.pem")"
    export TF_VAR_test_ssl_key_pem="$(cat "$cert_dir/test-key.pem")"
}

# Deploy test backend services
deploy_test_backends() {
    log_info "Deploying test backend services..."
    
    cd "$SCRIPT_DIR"
    
    # Generate SSL cert if not exists
    if [[ -z "$TF_VAR_test_ssl_cert_pem" ]]; then
        generate_test_ssl_cert
    fi
    
    # Deploy with testing enabled
    terraform apply \
        -var="enable_nlb_testing=true" \
        -var="create_nlb=true" \
        -var="enable_migration_testing=true" \
        -auto-approve
    
    log_success "Test backends deployed"
}

# Test NLB connectivity
test_nlb_connectivity() {
    log_info "Testing NLB connectivity..."
    
    # Get NLB DNS name
    local nlb_dns
    if terraform output nlb_dns_name &>/dev/null; then
        nlb_dns=$(terraform output -raw nlb_dns_name)
    else
        log_error "NLB DNS name not found in outputs"
        return 1
    fi
    
    log_info "Testing NLB: $nlb_dns"
    
    # Test HTTP endpoint (port 80)
    log_info "Testing HTTP endpoint (port 80)..."
    if curl -s --connect-timeout 10 -H "Host: $DOMAIN_NAME" "http://$nlb_dns" | grep -q "HTTP Backend"; then
        log_success "✅ HTTP endpoint working"
    else
        log_warning "⚠️ HTTP endpoint not responding"
    fi
    
    # Test HTTPS endpoint (port 8443 - alternative)
    log_info "Testing HTTPS endpoint (port 8443)..."
    if curl -k -s --connect-timeout 10 -H "Host: $DOMAIN_NAME" "https://$nlb_dns:8443" | grep -q "HTTPS Backend"; then
        log_success "✅ HTTPS endpoint working"
    else
        log_warning "⚠️ HTTPS endpoint not responding"
    fi
    
    # Test primary port 443 (current active target)
    log_info "Testing primary port 443..."
    local active_target=$(terraform output -raw migration_active_target 2>/dev/null || echo "ipv4")
    
    if [[ "$active_target" == "ipv4" ]]; then
        # Should be HTTP backend through NLB TLS termination
        if curl -s --connect-timeout 10 -H "Host: $DOMAIN_NAME" "https://$nlb_dns" | grep -q "HTTP Backend"; then
            log_success "✅ Port 443 working (IPv4 HTTP backend)"
        else
            log_warning "⚠️ Port 443 not responding"
        fi
    else
        # Should be HTTPS backend through TCP passthrough
        if curl -k -s --connect-timeout 10 -H "Host: $DOMAIN_NAME" "https://$nlb_dns" | grep -q "HTTPS Backend"; then
            log_success "✅ Port 443 working (IPv6 HTTPS backend)"
        else
            log_warning "⚠️ Port 443 not responding"
        fi
    fi
}

# Get target group health
check_target_group_health() {
    log_info "Checking target group health..."
    
    # Get target group ARNs
    local ipv4_tg_arn=$(terraform output -raw ipv4_target_group_arn 2>/dev/null || echo "")
    local ipv6_tg_arn=$(terraform output -raw ipv6_target_group_arn 2>/dev/null || echo "")
    
    if [[ -n "$ipv4_tg_arn" ]]; then
        log_info "IPv4 Target Group Health:"
        aws elbv2 describe-target-health --target-group-arn "$ipv4_tg_arn" --region "$AWS_REGION" \
            --query 'TargetHealthDescriptions[*].[Target.Id,TargetHealth.State,TargetHealth.Description]' \
            --output table
    fi
    
    if [[ -n "$ipv6_tg_arn" ]]; then
        log_info "IPv6 Target Group Health:"
        aws elbv2 describe-target-health --target-group-arn "$ipv6_tg_arn" --region "$AWS_REGION" \
            --query 'TargetHealthDescriptions[*].[Target.Id,TargetHealth.State,TargetHealth.Description]' \
            --output table
    fi
}

# Simulate ingress controller behavior
simulate_ingress_controller() {
    log_info "Simulating ingress controller behavior..."
    
    local bastion_ip=$(terraform output -raw bastion_public_ip)
    
    # SSH to bastion and register pod IPs with target group
    ssh -i ~/.ssh/flexible-elb-bastion-key ec2-user@"$bastion_ip" << 'EOF'
        # Get pod IPs for HTTPS service
        kubectl get pods -n test-backends -l app=test-https-backend -o jsonpath='{.items[*].status.podIP}'
        
        # Get service endpoint IPs
        kubectl get endpoints -n test-backends test-https-service -o jsonpath='{.subsets[*].addresses[*].ip}'
EOF
    
    log_info "This simulates what the ingress controller will do:"
    log_info "1. Create ALB/NLB target groups"
    log_info "2. Register pod IPs as targets"
    log_info "3. Configure health checks"
    log_info "4. Manage target registration/deregistration"
}

# Performance testing
run_performance_test() {
    log_info "Running performance test..."
    
    local nlb_dns=$(terraform output -raw nlb_dns_name)
    
    # Simple load test
    log_info "Running 100 requests to test load balancing..."
    
    for i in {1..100}; do
        curl -s -H "Host: $DOMAIN_NAME" "http://$nlb_dns" | grep -o "Pod: [^<]*" || true
    done | sort | uniq -c
    
    log_info "Load balancing distribution shown above"
}

# Cleanup test resources
cleanup_test_resources() {
    log_info "Cleaning up test resources..."
    
    terraform apply \
        -var="enable_nlb_testing=false" \
        -auto-approve
    
    # Remove test certificates
    rm -rf "$SCRIPT_DIR/test-certs"
    
    log_success "Test resources cleaned up"
}

# Main execution
main() {
    case "${1:-help}" in
        "cert")
            generate_test_ssl_cert
            ;;
        "deploy")
            deploy_test_backends
            ;;
        "test")
            test_nlb_connectivity
            ;;
        "health")
            check_target_group_health
            ;;
        "simulate")
            simulate_ingress_controller
            ;;
        "performance")
            run_performance_test
            ;;
        "cleanup")
            cleanup_test_resources
            ;;
        "full-test")
            generate_test_ssl_cert
            deploy_test_backends
            sleep 60  # Wait for services to be ready
            test_nlb_connectivity
            check_target_group_health
            simulate_ingress_controller
            ;;
        *)
            echo "Usage: $0 {cert|deploy|test|health|simulate|performance|cleanup|full-test}"
            echo ""
            echo "Commands:"
            echo "  cert        - Generate self-signed SSL certificate for testing"
            echo "  deploy      - Deploy test backend services"
            echo "  test        - Test NLB connectivity to backends"
            echo "  health      - Check target group health status"
            echo "  simulate    - Simulate ingress controller behavior"
            echo "  performance - Run performance test"
            echo "  cleanup     - Remove all test resources"
            echo "  full-test   - Run complete test suite"
            echo ""
            echo "Example workflow:"
            echo "  $0 full-test    # Complete testing"
            echo "  $0 cleanup      # Clean up when done"
            exit 1
            ;;
    esac
}

main "$@"
