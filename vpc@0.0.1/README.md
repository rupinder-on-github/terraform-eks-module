# VPC Module for EKS with IPv6 Support

A comprehensive Terraform module for creating AWS VPCs optimized for EKS clusters with full IPv4/IPv6 dual-stack support.

## Features

- **Dual-stack networking**: IPv4 and IPv6 support
- **EKS-optimized**: Pre-configured for EKS cluster requirements
- **High Availability**: Multi-AZ subnet distribution
- **Flexible NAT Gateway**: Single or per-AZ NAT Gateway options
- **VPC Flow Logs**: Optional logging for network monitoring
- **Cost Optimization**: Configurable single NAT Gateway option

## Architecture

### IPv4 Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    VPC (10.0.0.0/16)                       │
├─────────────────────────────────────────────────────────────┤
│  Public Subnets                │  Private Subnets          │
│  ┌─────────────────────────────┐│  ┌─────────────────────────┐│
│  │ 10.0.1.0/24 (AZ-a)         ││  │ 10.0.11.0/24 (AZ-a)    ││
│  │ ├─ Internet Gateway        ││  │ ├─ NAT Gateway          ││
│  │ └─ ELB                     ││  │ └─ EKS Nodes            ││
│  ├─────────────────────────────┤│  ├─────────────────────────┤│
│  │ 10.0.2.0/24 (AZ-b)         ││  │ 10.0.12.0/24 (AZ-b)    ││
│  │ ├─ Internet Gateway        ││  │ ├─ NAT Gateway          ││
│  │ └─ ELB                     ││  │ └─ EKS Nodes            ││
│  ├─────────────────────────────┤│  ├─────────────────────────┤│
│  │ 10.0.3.0/24 (AZ-c)         ││  │ 10.0.13.0/24 (AZ-c)    ││
│  │ ├─ Internet Gateway        ││  │ ├─ NAT Gateway          ││
│  │ └─ ELB                     ││  │ └─ EKS Nodes            ││
│  └─────────────────────────────┘│  └─────────────────────────┘│
└─────────────────────────────────────────────────────────────┘
```

### IPv6 Architecture

```
┌─────────────────────────────────────────────────────────────┐
│           VPC (10.1.0.0/16 + 2001:db8::/56)                │
├─────────────────────────────────────────────────────────────┤
│  Public Subnets                │  Private Subnets          │
│  ┌─────────────────────────────┐│  ┌─────────────────────────┐│
│  │ 10.1.1.0/24                ││  │ 10.1.11.0/24           ││
│  │ 2001:db8:0:0::/64          ││  │ 2001:db8:0:3::/64      ││
│  │ ├─ Internet Gateway (v4/v6)││  │ ├─ NAT GW (v4) + EIGW   ││
│  │ └─ ELB (dual-stack)        ││  │ └─ EKS Nodes (v4/v6)   ││
│  ├─────────────────────────────┤│  ├─────────────────────────┤│
│  │ 10.1.2.0/24                ││  │ 10.1.12.0/24           ││
│  │ 2001:db8:0:1::/64          ││  │ 2001:db8:0:4::/64      ││
│  │ ├─ Internet Gateway (v4/v6)││  │ ├─ NAT GW (v4) + EIGW   ││
│  │ └─ ELB (dual-stack)        ││  │ └─ EKS Nodes (v4/v6)   ││
│  ├─────────────────────────────┤│  ├─────────────────────────┤│
│  │ 10.1.3.0/24                ││  │ 10.1.13.0/24           ││
│  │ 2001:db8:0:2::/64          ││  │ 2001:db8:0:5::/64      ││
│  │ ├─ Internet Gateway (v4/v6)││  │ ├─ NAT GW (v4) + EIGW   ││
│  │ └─ ELB (dual-stack)        ││  │ └─ EKS Nodes (v4/v6)   ││
│  └─────────────────────────────┘│  └─────────────────────────┘│
└─────────────────────────────────────────────────────────────┘
```

## Usage

### Basic IPv4 VPC

```hcl
module "vpc" {
  source = "./vpc@0.0.1"

  vpc_name = "my-eks-vpc"
  vpc_cidr = "10.0.0.0/16"

  public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  private_subnet_cidrs = ["10.0.11.0/24", "10.0.12.0/24", "10.0.13.0/24"]

  enable_nat_gateway = true
  single_nat_gateway = false

  tags = {
    Environment = "production"
    Project     = "my-project"
  }
}
```

### IPv6-enabled VPC

```hcl
module "vpc" {
  source = "./vpc@0.0.1"

  vpc_name = "my-eks-ipv6-vpc"
  vpc_cidr = "10.1.0.0/16"

  # Enable IPv6
  enable_ipv6 = true

  public_subnet_cidrs  = ["10.1.1.0/24", "10.1.2.0/24", "10.1.3.0/24"]
  private_subnet_cidrs = ["10.1.11.0/24", "10.1.12.0/24", "10.1.13.0/24"]

  enable_nat_gateway = true
  single_nat_gateway = false

  tags = {
    Environment = "production"
    Project     = "my-ipv6-project"
    IPv6Enabled = "true"
  }
}
```

## Testing Your EKS Module

### 1. IPv4 Cluster Test

```bash
cd examples/ipv4-cluster
terraform init
terraform plan
terraform apply
```

### 2. IPv6 Cluster Test

```bash
cd examples/ipv6-cluster
terraform init
terraform plan
terraform apply
```

### 3. Connect to Clusters

```bash
# IPv4 cluster
aws eks update-kubeconfig --region us-west-2 --name test-ipv4-cluster

# IPv6 cluster
aws eks update-kubeconfig --region us-west-2 --name test-ipv6-cluster
```

### 4. Verify IPv6 Configuration

```bash
# Check cluster configuration
kubectl get nodes -o wide

# Check service CIDR
kubectl cluster-info dump | grep -i service-cluster-ip-range

# Deploy test workload
kubectl create deployment nginx --image=nginx
kubectl expose deployment nginx --port=80 --type=LoadBalancer

# Check service IP family
kubectl get svc nginx -o yaml | grep -A 5 -B 5 ipFamilies
```

## 10.0.0.0/8 CIDR Breakdown Examples

### Small Deployments (10.0.0.0/16)

```hcl
vpc_cidr = "10.0.0.0/16"
public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
private_subnet_cidrs = ["10.0.11.0/24", "10.0.12.0/24", "10.0.13.0/24"]
```

### Medium Deployments (10.0.0.0/14)

```hcl
vpc_cidr = "10.0.0.0/14"
public_subnet_cidrs  = ["10.0.0.0/20", "10.1.0.0/20", "10.2.0.0/20"]
private_subnet_cidrs = ["10.0.16.0/20", "10.1.16.0/20", "10.2.16.0/20"]
```

### Large Deployments (10.0.0.0/12)

```hcl
vpc_cidr = "10.0.0.0/12"
public_subnet_cidrs  = ["10.0.0.0/16", "10.1.0.0/16", "10.2.0.0/16"]
private_subnet_cidrs = ["10.4.0.0/16", "10.5.0.0/16", "10.6.0.0/16"]
```

### Multi-Region Strategy

```hcl
# us-west-2
vpc_cidr = "10.0.0.0/16"

# us-east-1
vpc_cidr = "10.1.0.0/16"

# eu-west-1
vpc_cidr = "10.2.0.0/16"
```

## Requirements

| Name      | Version |
| --------- | ------- |
| terraform | >= 1.0  |
| aws       | ~> 5.0  |

## Providers

| Name | Version |
| ---- | ------- |
| aws  | ~> 5.0  |

## Inputs

| Name                 | Description                                      | Type           | Default                                            | Required |
| -------------------- | ------------------------------------------------ | -------------- | -------------------------------------------------- | :------: |
| vpc_name             | Name of the VPC                                  | `string`       | n/a                                                |   yes    |
| vpc_cidr             | CIDR block for the VPC                           | `string`       | `"10.0.0.0/16"`                                    |    no    |
| enable_ipv6          | Enable IPv6 for the VPC                          | `bool`         | `false`                                            |    no    |
| public_subnet_cidrs  | List of CIDR blocks for public subnets           | `list(string)` | `["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]`    |    no    |
| private_subnet_cidrs | List of CIDR blocks for private subnets          | `list(string)` | `["10.0.11.0/24", "10.0.12.0/24", "10.0.13.0/24"]` |    no    |
| enable_nat_gateway   | Enable NAT Gateway for private subnets           | `bool`         | `true`                                             |    no    |
| single_nat_gateway   | Use a single NAT Gateway for all private subnets | `bool`         | `false`                                            |    no    |
| enable_flow_logs     | Enable VPC Flow Logs                             | `bool`         | `false`                                            |    no    |
| tags                 | Tags to apply to all resources                   | `map(string)`  | `{}`                                               |    no    |

## Outputs

| Name                      | Description                                       |
| ------------------------- | ------------------------------------------------- |
| vpc_id                    | ID of the VPC                                     |
| vpc_cidr_block            | CIDR block of the VPC                             |
| vpc_ipv6_cidr_block       | IPv6 CIDR block of the VPC                        |
| public_subnet_ids         | List of public subnet IDs                         |
| private_subnet_ids        | List of private subnet IDs                        |
| eks_cluster_subnet_ids    | Subnet IDs suitable for EKS cluster control plane |
| eks_node_group_subnet_ids | Subnet IDs suitable for EKS node groups           |
| network_summary           | Summary of network configuration                  |

## Cost Optimization

### Single NAT Gateway

For development/testing environments, use a single NAT Gateway:

```hcl
enable_nat_gateway = true
single_nat_gateway = true  # Saves ~$45/month per additional NAT Gateway
```

### Disable VPC Flow Logs

For cost-sensitive environments:

```hcl
enable_flow_logs = false  # Saves CloudWatch Logs costs
```

## IPv6 Considerations

1. **AWS Charges**: IPv6 addresses are free, but data transfer costs apply
2. **Security Groups**: IPv6 rules need separate configuration
3. **Load Balancers**: ALB supports dual-stack, NLB requires separate configuration
4. **DNS**: Route53 supports AAAA records for IPv6

## Testing Checklist

- [ ] VPC created with correct CIDR ranges
- [ ] Public subnets have Internet Gateway routes
- [ ] Private subnets have NAT Gateway routes (IPv4) and EIGW routes (IPv6)
- [ ] Subnets span multiple AZs
- [ ] EKS cluster deploys successfully
- [ ] Node groups join the cluster
- [ ] Pods can reach the internet
- [ ] Services get correct IP family assignments
- [ ] Load balancers work with dual-stack (IPv6)

## Troubleshooting

### Common IPv6 Issues

1. **Pods not getting IPv6 addresses**: Check VPC CNI configuration
2. **Services not accessible via IPv6**: Verify security group rules
3. **Load balancer issues**: Ensure ALB is configured for dual-stack

### Common IPv4 Issues

1. **Pods can't reach internet**: Check NAT Gateway configuration
2. **EKS cluster creation fails**: Verify subnet tags and route tables
3. **Node groups fail to join**: Check security group rules

## Examples

See the `examples/` directory for complete working examples:

- `examples/ipv4-cluster/`: IPv4-only EKS cluster
- `examples/ipv6-cluster/`: IPv6-enabled EKS cluster

Both examples include complete VPC + EKS configurations ready for testing.
