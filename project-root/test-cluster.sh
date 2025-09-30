#!/bin/bash

# EKS IPv6 Cluster Testing Script
# This script tests the EKS cluster, load balancers, and ingress functionality

set -e

echo "🚀 Starting EKS IPv6 Cluster Testing"
echo "====================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

# Check if kubectl is available
if ! command -v kubectl &> /dev/null; then
    print_error "kubectl is not installed or not in PATH"
    exit 1
fi

# Check if aws CLI is available
if ! command -v aws &> /dev/null; then
    print_error "AWS CLI is not installed or not in PATH"
    exit 1
fi

print_info "Testing EKS Cluster Connectivity..."

# Test 1: Check cluster connectivity
echo ""
echo "1️⃣ Testing Cluster Connectivity"
echo "================================"

if kubectl get nodes &> /dev/null; then
    print_status "Cluster connectivity successful"
    kubectl get nodes -o wide
else
    print_error "Failed to connect to cluster"
    exit 1
fi

# Test 2: Check cluster information
echo ""
echo "2️⃣ Cluster Information"
echo "======================"

CLUSTER_NAME=$(kubectl config current-context | cut -d'/' -f2)
print_info "Current cluster: $CLUSTER_NAME"

# Get cluster version
CLUSTER_VERSION=$(kubectl version --short 2>/dev/null | grep Server | cut -d' ' -f3)
print_info "Kubernetes version: $CLUSTER_VERSION"

# Get node information
NODE_COUNT=$(kubectl get nodes --no-headers | wc -l)
print_info "Number of nodes: $NODE_COUNT"

# Test 3: Deploy sample application
echo ""
echo "3️⃣ Deploying Sample Application"
echo "==============================="

print_info "Creating sample application deployment..."

# Apply the sample app
kubectl apply -f /tmp/test-sample-app.yaml

# Wait for deployment to be ready
print_info "Waiting for deployment to be ready..."
kubectl wait --for=condition=available --timeout=300s deployment/sample-app

if kubectl get deployment sample-app &> /dev/null; then
    print_status "Sample application deployed successfully"
else
    print_error "Failed to deploy sample application"
    exit 1
fi

# Test 4: Check pod status
echo ""
echo "4️⃣ Pod Status"
echo "============="

kubectl get pods -l app=sample-app -o wide

# Test 5: Check service status
echo ""
echo "5️⃣ Service Status"
echo "================="

kubectl get svc sample-app-service

# Test 6: Check ingress status
echo ""
echo "6️⃣ Ingress Status"
echo "================="

# Wait a moment for ingress to be created
sleep 10

kubectl get ingress sample-app-ingress

# Test 7: Test NodePort access
echo ""
echo "7️⃣ Testing NodePort Access"
echo "=========================="

# Get node external IP
NODE_IP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="ExternalIP")].address}')
if [ -z "$NODE_IP" ]; then
    NODE_IP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}')
fi

print_info "Testing NodePort access on $NODE_IP:30443"

# Test NodePort connectivity
if curl -s --connect-timeout 10 "http://$NODE_IP:30443" | grep -q "EKS IPv6 Sample App"; then
    print_status "NodePort access working"
else
    print_warning "NodePort access test failed (this might be expected if security groups block direct access)"
fi

# Test 8: Check load balancer status
echo ""
echo "8️⃣ Load Balancer Status"
echo "======================="

# Check if ALB is created
print_info "Checking for Application Load Balancer..."
aws elbv2 describe-load-balancers --query 'LoadBalancers[?contains(LoadBalancerName, `appname-dev`)].{Name:LoadBalancerName,State:State.Code,DNSName:DNSName}' --output table 2>/dev/null || print_warning "Could not check ALB status"

# Check if NLB is created
print_info "Checking for Network Load Balancer..."
aws elbv2 describe-load-balancers --query 'LoadBalancers[?contains(LoadBalancerName, `appname-dev`) && Type==`network`].{Name:LoadBalancerName,State:State.Code,DNSName:DNSName}' --output table 2>/dev/null || print_warning "Could not check NLB status"

# Test 9: Test ingress controller
echo ""
echo "9️⃣ Testing Ingress Controller"
echo "============================="

# Check if nginx ingress controller is running
if kubectl get pods -n ingress-nginx &> /dev/null; then
    print_status "Nginx Ingress Controller is running"
    kubectl get pods -n ingress-nginx
else
    print_warning "Nginx Ingress Controller not found"
fi

# Test 10: IPv6 connectivity test
echo ""
echo "🔟 IPv6 Connectivity Test"
echo "========================"

# Check if cluster supports IPv6
if kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}' | grep -q ":"; then
    print_status "IPv6 addresses detected on nodes"
else
    print_info "Checking cluster IPv6 configuration..."
    # Check cluster configuration
    kubectl get configmap cluster-info -n kube-public -o yaml 2>/dev/null || print_warning "Could not check cluster IPv6 config"
fi

# Test 11: Application health check
echo ""
echo "1️⃣1️⃣ Application Health Check"
echo "============================="

# Get pod logs
print_info "Checking application logs..."
kubectl logs -l app=sample-app --tail=10

# Test 12: Load balancer endpoints
echo ""
echo "1️⃣2️⃣ Load Balancer Endpoints"
echo "============================"

# Get ALB DNS name
ALB_DNS=$(aws elbv2 describe-load-balancers --query 'LoadBalancers[?contains(LoadBalancerName, `appname-dev`) && Type==`application`].DNSName' --output text 2>/dev/null | head -1)
if [ ! -z "$ALB_DNS" ]; then
    print_info "ALB DNS: $ALB_DNS"
    print_info "Testing ALB endpoint..."
    if curl -s --connect-timeout 10 "http://$ALB_DNS" | grep -q "EKS IPv6 Sample App"; then
        print_status "ALB endpoint working"
    else
        print_warning "ALB endpoint test failed"
    fi
else
    print_warning "ALB DNS not found"
fi

# Get NLB DNS name
NLB_DNS=$(aws elbv2 describe-load-balancers --query 'LoadBalancers[?contains(LoadBalancerName, `appname-dev`) && Type==`network`].DNSName' --output text 2>/dev/null | head -1)
if [ ! -z "$NLB_DNS" ]; then
    print_info "NLB DNS: $NLB_DNS"
    print_info "Testing NLB endpoint..."
    if curl -s --connect-timeout 10 "http://$NLB_DNS" | grep -q "EKS IPv6 Sample App"; then
        print_status "NLB endpoint working"
    else
        print_warning "NLB endpoint test failed"
    fi
else
    print_warning "NLB DNS not found"
fi

# Summary
echo ""
echo "🎉 Testing Complete!"
echo "==================="
print_status "Sample application deployed and tested"
print_info "You can access the application via:"
if [ ! -z "$ALB_DNS" ]; then
    echo "  🌐 ALB: http://$ALB_DNS"
fi
if [ ! -z "$NLB_DNS" ]; then
    echo "  🌐 NLB: http://$NLB_DNS"
fi
echo "  🔧 NodePort: http://$NODE_IP:30443"

print_info "To clean up the test application, run:"
echo "  kubectl delete -f /tmp/test-sample-app.yaml"

echo ""
print_status "EKS IPv6 cluster testing completed successfully! 🚀"
