#!/bin/bash

# Deploy Script for Terraform + Terragrunt EKS Project
# This script demonstrates how to deploy the infrastructure

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check prerequisites
check_prerequisites() {
    print_status "Checking prerequisites..."
    
    # Check if terraform is installed
    if ! command -v terraform &> /dev/null; then
        print_error "Terraform is not installed. Please install Terraform >= 1.0"
        exit 1
    fi
    
    # Check if terragrunt is installed
    if ! command -v terragrunt &> /dev/null; then
        print_error "Terragrunt is not installed. Please install Terragrunt >= 0.50"
        exit 1
    fi
    
    # Check if aws cli is installed
    if ! command -v aws &> /dev/null; then
        print_error "AWS CLI is not installed. Please install AWS CLI"
        exit 1
    fi
    
    # Check AWS credentials
    if ! aws sts get-caller-identity &> /dev/null; then
        print_error "AWS credentials not configured. Please run 'aws configure'"
        exit 1
    fi
    
    print_status "All prerequisites met!"
}

# Deploy VPC
deploy_vpc() {
    print_status "Deploying VPC..."
    cd accounts/appname/dev/eksinfra/vpc
    
    print_status "Running terragrunt plan for VPC..."
    terragrunt plan
    
    read -p "Do you want to apply the VPC changes? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        print_status "Applying VPC changes..."
        terragrunt apply
        print_status "VPC deployed successfully!"
    else
        print_warning "VPC deployment cancelled."
        exit 0
    fi
}

# Deploy EKS
deploy_eks() {
    print_status "Deploying EKS cluster..."
    cd ../eks
    
    print_status "Running terragrunt plan for EKS..."
    terragrunt plan
    
    read -p "Do you want to apply the EKS changes? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        print_status "Applying EKS changes..."
        terragrunt apply
        print_status "EKS cluster deployed successfully!"
    else
        print_warning "EKS deployment cancelled."
        exit 0
    fi
}

# Configure kubectl
configure_kubectl() {
    print_status "Configuring kubectl..."
    
    # Get cluster name from env.hcl
    CLUSTER_NAME=$(grep 'cluster_name' ../env.hcl | cut -d'"' -f2)
    AWS_REGION=$(grep 'aws_region' ../env.hcl | cut -d'"' -f2)
    
    print_status "Updating kubeconfig for cluster: $CLUSTER_NAME in region: $AWS_REGION"
    aws eks update-kubeconfig --region $AWS_REGION --name $CLUSTER_NAME
    
    print_status "Testing kubectl connection..."
    if kubectl get nodes &> /dev/null; then
        print_status "kubectl configured successfully!"
        kubectl get nodes
    else
        print_warning "kubectl configuration may have issues. Please check manually."
    fi
}

# Deploy all at once
deploy_all() {
    print_status "Deploying all infrastructure at once..."
    cd accounts/appname/dev/eksinfra
    
    print_status "Running terragrunt run-all plan..."
    terragrunt run-all plan
    
    read -p "Do you want to apply all changes? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        print_status "Applying all changes..."
        terragrunt run-all apply
        print_status "All infrastructure deployed successfully!"
        
        # Configure kubectl after deployment
        configure_kubectl
    else
        print_warning "Deployment cancelled."
        exit 0
    fi
}

# Destroy infrastructure
destroy_infrastructure() {
    print_warning "This will destroy all infrastructure!"
    read -p "Are you sure you want to continue? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        print_status "Destroying infrastructure..."
        cd accounts/appname/dev/eksinfra
        terragrunt run-all destroy
        print_status "Infrastructure destroyed!"
    else
        print_warning "Destruction cancelled."
    fi
}

# Main menu
show_menu() {
    echo "Terraform + Terragrunt EKS Deployment Script"
    echo "============================================="
    echo "1. Deploy VPC only"
    echo "2. Deploy EKS only (requires VPC)"
    echo "3. Deploy all infrastructure"
    echo "4. Configure kubectl"
    echo "5. Destroy all infrastructure"
    echo "6. Exit"
    echo
}

# Main execution
main() {
    check_prerequisites
    
    while true; do
        show_menu
        read -p "Select an option (1-6): " choice
        
        case $choice in
            1)
                deploy_vpc
                ;;
            2)
                deploy_eks
                ;;
            3)
                deploy_all
                ;;
            4)
                configure_kubectl
                ;;
            5)
                destroy_infrastructure
                ;;
            6)
                print_status "Exiting..."
                exit 0
                ;;
            *)
                print_error "Invalid option. Please select 1-6."
                ;;
        esac
        
        echo
        read -p "Press Enter to continue..."
        echo
    done
}

# Run main function
main
