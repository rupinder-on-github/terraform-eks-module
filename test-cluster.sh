#!/bin/bash
# test-cluster.sh
# Quick script to test EKS cluster deployments

set -e

echo "🚀 EKS Cluster Testing Script"
echo "=============================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check prerequisites
print_status "Checking prerequisites..."

if ! command -v terraform &> /dev/null; then
    print_error "Terraform is not installed"
    exit 1
fi

if ! command -v aws &> /dev/null; then
    print_error "AWS CLI is not installed"
    exit 1
fi

if ! command -v kubectl &> /dev/null; then
    print_warning "kubectl is not installed - you won't be able to test cluster connectivity"
fi

print_success "Prerequisites check completed"

# Function to test a cluster configuration
test_cluster() {
    local cluster_type=$1
    local example_dir="vpc@0.0.1/examples/${cluster_type}-cluster"
    
    print_status "Testing ${cluster_type} cluster configuration..."
    
    if [ ! -d "$example_dir" ]; then
        print_error "Example directory $example_dir not found"
        return 1
    fi
    
    cd "$example_dir"
    
    # Initialize Terraform
    print_status "Initializing Terraform..."
    if terraform init; then
        print_success "Terraform initialized"
    else
        print_error "Terraform initialization failed"
        cd - > /dev/null
        return 1
    fi
    
    # Validate configuration
    print_status "Validating Terraform configuration..."
    if terraform validate; then
        print_success "Configuration is valid"
    else
        print_error "Configuration validation failed"
        cd - > /dev/null
        return 1
    fi
    
    # Plan deployment
    print_status "Creating Terraform plan..."
    if terraform plan -out=tfplan; then
        print_success "Plan created successfully"
    else
        print_error "Plan creation failed"
        cd - > /dev/null
        return 1
    fi
    
    print_success "${cluster_type} cluster configuration test completed"
    cd - > /dev/null
    return 0
}

# Function to deploy a cluster
deploy_cluster() {
    local cluster_type=$1
    local example_dir="vpc@0.0.1/examples/${cluster_type}-cluster"
    
    print_status "Deploying ${cluster_type} cluster..."
    
    cd "$example_dir"
    
    if terraform apply tfplan; then
        print_success "${cluster_type} cluster deployed successfully"
        
        # Get cluster info
        print_status "Getting cluster information..."
        terraform output
        
        # Update kubeconfig if kubectl is available
        if command -v kubectl &> /dev/null; then
            local cluster_name=$(terraform output -raw cluster_name 2>/dev/null || echo "")
            local aws_region=${AWS_DEFAULT_REGION:-us-east-2}
            
            if [ -n "$cluster_name" ]; then
                print_status "Updating kubeconfig for cluster: $cluster_name"
                aws eks update-kubeconfig --region "$aws_region" --name "$cluster_name"
                
                print_status "Testing cluster connectivity..."
                if kubectl get nodes; then
                    print_success "Cluster is accessible and nodes are ready"
                else
                    print_warning "Cluster deployed but nodes may not be ready yet"
                fi
            fi
        fi
    else
        print_error "${cluster_type} cluster deployment failed"
        cd - > /dev/null
        return 1
    fi
    
    cd - > /dev/null
    return 0
}

# Function to destroy a cluster
destroy_cluster() {
    local cluster_type=$1
    local example_dir="vpc@0.0.1/examples/${cluster_type}-cluster"
    
    print_status "Destroying ${cluster_type} cluster..."
    
    cd "$example_dir"
    
    if terraform destroy -auto-approve; then
        print_success "${cluster_type} cluster destroyed successfully"
    else
        print_error "${cluster_type} cluster destruction failed"
        cd - > /dev/null
        return 1
    fi
    
    cd - > /dev/null
    return 0
}

# Main menu
case "${1:-}" in
    "test-ipv4")
        test_cluster "ipv4"
        ;;
    "test-ipv6")
        test_cluster "ipv6"
        ;;
    "test-all")
        test_cluster "ipv4" && test_cluster "ipv6"
        ;;
    "deploy-ipv4")
        deploy_cluster "ipv4"
        ;;
    "deploy-ipv6")
        deploy_cluster "ipv6"
        ;;
    "destroy-ipv4")
        destroy_cluster "ipv4"
        ;;
    "destroy-ipv6")
        destroy_cluster "ipv6"
        ;;
    "help"|"")
        echo "Usage: $0 {test-ipv4|test-ipv6|test-all|deploy-ipv4|deploy-ipv6|destroy-ipv4|destroy-ipv6}"
        echo ""
        echo "Commands:"
        echo "  test-ipv4     - Test IPv4 cluster configuration (validate only)"
        echo "  test-ipv6     - Test IPv6 cluster configuration (validate only)"
        echo "  test-all      - Test both configurations"
        echo "  deploy-ipv4   - Deploy IPv4 cluster"
        echo "  deploy-ipv6   - Deploy IPv6 cluster"
        echo "  destroy-ipv4  - Destroy IPv4 cluster"
        echo "  destroy-ipv6  - Destroy IPv6 cluster"
        echo ""
        echo "Examples:"
        echo "  $0 test-all              # Validate both configurations"
        echo "  $0 deploy-ipv4           # Deploy IPv4 cluster"
        echo "  $0 deploy-ipv6           # Deploy IPv6 cluster"
        echo ""
        echo "Prerequisites:"
        echo "  - Terraform >= 1.0"
        echo "  - AWS CLI configured"
        echo "  - kubectl (optional, for cluster testing)"
        echo ""
        echo "Environment Variables:"
        echo "  AWS_DEFAULT_REGION       # AWS region (default: us-east-2)"
        echo "  AWS_PROFILE              # AWS profile to use"
        ;;
    *)
        print_error "Unknown command: $1"
        echo "Run '$0 help' for usage information"
        exit 1
        ;;
esac
