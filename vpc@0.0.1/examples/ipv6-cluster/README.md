# Private IPv6 EKS Cluster with ALB

This example creates a **fully private IPv6 EKS cluster** with secure access via bastion host and ALB for applications.

## 🛡️ **Security Architecture**

```
Internet
    ↓
┌─────────────────────────────────────────────────────────────┐
│                    Public Subnets                           │
│  ┌─────────────────┐    ┌─────────────────────────────────┐ │
│  │  Bastion Host   │    │   Application Load Balancer    │ │
│  │  (SSH Access)   │    │   (App Traffic - IPv4/IPv6)    │ │
│  └─────────────────┘    └─────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
                           ↓
┌─────────────────────────────────────────────────────────────┐
│                   Private Subnets                          │
│  ┌─────────────────────────────────────────────────────────┐ │
│  │            EKS Cluster (Private Endpoint)              │ │
│  │  ┌─────────────────┐    ┌─────────────────────────────┐ │ │
│  │  │   Node 1        │    │        Node 2               │ │ │
│  │  │ (IPv4 + IPv6)   │    │    (IPv4 + IPv6)           │ │ │
│  │  └─────────────────┘    └─────────────────────────────┘ │ │
│  └─────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
```

## 🔒 **Private Cluster Benefits**

1. **Enhanced Security**: No public API endpoint
2. **Network Isolation**: Control plane only accessible from VPC
3. **Compliance**: Meets strict security requirements
4. **Cost Optimization**: Reduced data transfer costs

## 🚀 **What Gets Created**

### **VPC Infrastructure:**

- VPC with IPv4 (`10.1.0.0/16`) + IPv6 (AWS-assigned)
- 3 Public subnets (ALB, bastion, NAT gateways)
- 3 Private subnets (EKS cluster + nodes)
- Internet Gateway + Egress-only Gateway
- NAT Gateways for outbound internet access

### **EKS Cluster (Private):**

- **Private endpoint only** (no public internet access)
- **2 nodes** in private subnets
- **IPv6 support** with dual-stack networking
- **Amazon Linux 2** nodes (reliable)

### **Access Infrastructure:**

- **Bastion host** for secure SSH access
- **ALB** for application traffic (dual-stack IPv4/IPv6)
- **Security groups** with minimal required access

## 📋 **Prerequisites**

1. **SSH Key Pair**: Generate your SSH key

   ```bash
   ssh-keygen -t rsa -b 2048 -f ~/.ssh/eks-bastion-key
   ```

2. **Update variables**: Edit `terraform.tfvars` with your public key

## 🛠️ **Deployment**

### **1. Configure SSH Key**

```bash
# Generate SSH key pair
ssh-keygen -t rsa -b 2048 -f ~/.ssh/eks-bastion-key

# Copy public key content
cat ~/.ssh/eks-bastion-key.pub
```

### **2. Create terraform.tfvars**

```hcl
aws_region = "us-east-2"

# Replace with your actual public key
bastion_public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQC... your-email@domain.com"

# Optional: Domain configuration
domain_name = ""
route53_zone_id = ""
```

### **3. Deploy**

```bash
terraform init
terraform plan
terraform apply
```

## 🔐 **Accessing the Private Cluster**

### **1. SSH to Bastion Host**

```bash
# Get bastion IP from Terraform output
terraform output bastion_public_ip

# SSH to bastion
ssh -i ~/.ssh/eks-bastion-key ec2-user@<BASTION_IP>
```

### **2. Configure kubectl on Bastion**

```bash
# From bastion host
aws eks update-kubeconfig --region us-east-2 --name test-ipv6-cluster

# Test cluster access
kubectl get nodes
kubectl get pods --all-namespaces
```

### **3. Deploy Test Application**

```bash
# Create test deployment
kubectl create deployment nginx --image=nginx

# Expose via LoadBalancer (will use ALB)
kubectl expose deployment nginx --port=80 --type=LoadBalancer

# Check service
kubectl get svc nginx
```

## 🌐 **IPv6 Features**

- **Dual-stack ALB**: Accessible via IPv4 and IPv6
- **IPv6 nodes**: All nodes get IPv6 addresses
- **IPv6 services**: Kubernetes services support IPv6
- **IPv6 routing**: Proper egress via Egress-only Gateway

## 💰 **Cost Optimization**

- **t3.small nodes**: ~$30/month for 2 nodes
- **t3.micro bastion**: ~$8/month (Free Tier eligible)
- **ALB**: ~$16/month base cost
- **NAT Gateways**: ~$135/month (3 gateways for HA)

**Total**: ~$189/month for full private IPv6 cluster

## 🔧 **Troubleshooting**

### **Can't access cluster from bastion:**

```bash
# Check if bastion can reach private endpoint
curl -k https://<CLUSTER_ENDPOINT>/healthz

# Check security groups
aws ec2 describe-security-groups --region us-east-2
```

### **Nodes not joining:**

```bash
# Check node group status
aws eks describe-nodegroup --cluster-name test-ipv6-cluster --nodegroup-name <NODE_GROUP_NAME> --region us-east-2

# Check Auto Scaling Group
aws autoscaling describe-auto-scaling-groups --region us-east-2
```

## 🎯 **Key Differences from Public Cluster**

| Aspect           | Public Cluster      | Private Cluster        |
| ---------------- | ------------------- | ---------------------- |
| **API Endpoint** | Internet accessible | VPC only               |
| **Node Access**  | Direct internet     | Via bastion/VPN        |
| **Security**     | Medium              | High                   |
| **Compliance**   | Basic               | Enterprise-ready       |
| **Cost**         | Lower               | Higher (bastion + ALB) |

This configuration gives you a **production-ready, secure, private IPv6 EKS cluster** with proper access controls! 🚀
