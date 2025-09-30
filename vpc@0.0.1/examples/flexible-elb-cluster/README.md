# Flexible ELB Cluster Example

This example demonstrates how to set up an EKS cluster that supports **both** load balancer approaches:

## 🎯 **Two Approaches Supported:**

### **1. Existing Approach (NodePort)**

```
ALB → NodePort 30443 → Ingress Pod → Backend Service → Application Pod
```

### **2. New Approach (Direct Ingress)**

```
ALB → Ingress Pod → Backend Service → Application Pod
```

## 🚀 **Quick Start:**

### **Deploy Base Cluster:**

```bash
# Initialize
terraform init

# Deploy with existing approach
terraform apply -var="use_nodeport_approach=true" -var="enable_ingress_nginx=false"

# Or deploy with new approach
terraform apply -var="use_nodeport_approach=false" -var="enable_ingress_nginx=false"
```

### **Access Cluster:**

```bash
# SSH to bastion
ssh -i ~/.ssh/flexible-elb-bastion-key ec2-user@<BASTION_IP>

# Setup kubectl
./setup-kubectl.sh

# Check cluster
kubectl get nodes
```

## 🔧 **Configuration Options:**

### **Variables:**

- `use_nodeport_approach` - Switch between approaches (default: `false`)
- `enable_ingress_nginx` - Install Ingress Nginx via Helm (default: `false`)
- `enable_sample_app` - Deploy test application (default: `false`)
- `existing_nodeport` - NodePort for existing approach (default: `30443`)

### **Switch Between Approaches:**

```bash
# Switch to existing approach
terraform apply -var="use_nodeport_approach=true"

# Switch to new approach
terraform apply -var="use_nodeport_approach=false"
```

## 📊 **What's Included:**

### **✅ Infrastructure:**

- **EKS Cluster** with AWS Load Balancer Controller
- **ALB** with flexible target group configuration
- **VPC** with public/private subnets
- **Bastion Host** for secure access
- **Security Groups** allowing both approaches

### **✅ Kubernetes Components:**

- **AWS Load Balancer Controller** (via EKS Blueprints)
- **Ingress Nginx** (optional, via Helm)
- **Sample Application** (optional, for testing)

## 🔄 **Testing Both Approaches:**

### **1. Test Existing Approach:**

```bash
# Enable existing approach
terraform apply -var="use_nodeport_approach=true" -var="enable_ingress_nginx=true" -var="enable_sample_app=true"

# Check NodePort service
kubectl get svc -n sample-app

# Test via ALB
curl http://<ALB_DNS_NAME>
```

### **2. Test New Approach:**

```bash
# Switch to new approach
terraform apply -var="use_nodeport_approach=false" -var="enable_ingress_nginx=true" -var="enable_sample_app=true"

# Check ingress
kubectl get ingress -n sample-app

# Test via ALB (managed by AWS Load Balancer Controller)
curl http://<INGRESS_ALB_DNS_NAME>
```

## 🎛️ **Production Usage:**

### **For ArgoCD Installation:**

```bash
# Deploy base cluster without ingress
terraform apply -var="enable_ingress_nginx=false"

# Install ingress via ArgoCD later
# ArgoCD will manage ingress controller lifecycle
```

### **Switch Traffic Between Clusters:**

1. **Deploy new cluster** with same ALB configuration
2. **Update target groups** to point to new cluster nodes
3. **Gradually shift traffic** using weighted routing
4. **Decommission old cluster** after validation

## 💰 **Cost Optimization:**

- **Daily Cost**: ~$8-12 USD
- **Use Spot Instances**: Add `capacity_type = "SPOT"` for 70% savings
- **Single NAT**: Already optimized with `single_nat_gateway = true`

## 🔍 **Monitoring:**

```bash
# Check AWS Load Balancer Controller
kubectl get pods -n kube-system | grep aws-load-balancer-controller

# Check ingress status
kubectl get ingress --all-namespaces

# Check target groups (existing approach)
aws elbv2 describe-target-groups --region us-east-2
```

This setup gives you **maximum flexibility** to test both approaches and seamlessly switch between them! 🎯
