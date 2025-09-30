# Terraform EKS Module

A comprehensive Terraform module for creating Amazon Elastic Kubernetes Service (EKS) clusters with IPv4/IPv6 support, managed node groups, and extensive configuration options.

## Features

- **EKS Cluster**: Full-featured EKS cluster using the official `terraform-aws-modules/eks/aws` module
- **IPv4/IPv6 Support**: Toggle between IPv4 and IPv6 networking
- **Managed Node Groups**: Support for multiple EKS managed node groups
- **Security Groups**: Configurable cluster and node security groups
- **IAM Integration**: IRSA (IAM Roles for Service Accounts) support
- **Cluster Addons**: Pre-configured essential addons (CoreDNS, kube-proxy, VPC CNI, EBS CSI driver)
- **Logging**: CloudWatch integration for cluster logging
- **Encryption**: Optional cluster encryption configuration
- **Comprehensive Validation**: Input validation for all variables

## Usage

### Basic Example

```hcl
module "eks" {
  source = "./eks@0.0.1"

  cluster_name    = "my-eks-cluster"
  cluster_version = "1.28"

  vpc_id     = "vpc-12345678"
  subnet_ids = ["subnet-12345678", "subnet-87654321", "subnet-11111111"]

  eks_managed_node_groups = {
    default = {
      name           = "default-node-group"
      instance_types = ["t3.medium"]
      min_size       = 1
      max_size       = 3
      desired_size   = 2
    }
  }

  tags = {
    Environment = "development"
    Project     = "my-project"
  }
}
```

### IPv6 Example

```hcl
module "eks" {
  source = "./eks@0.0.1"

  cluster_name    = "my-eks-cluster-ipv6"
  cluster_version = "1.28"
  enable_ipv6     = true

  vpc_id     = "vpc-12345678"
  subnet_ids = ["subnet-12345678", "subnet-87654321"]

  cluster_service_ipv6_cidr = "fd00::/108"

  eks_managed_node_groups = {
    default = {
      name           = "default-node-group"
      instance_types = ["t3.medium"]
      min_size       = 1
      max_size       = 3
      desired_size   = 2
    }
  }

  tags = {
    Environment = "production"
    IPv6Enabled = "true"
  }
}
```

### Advanced Example with Multiple Node Groups

```hcl
module "eks" {
  source = "./eks@0.0.1"

  cluster_name    = "production-eks-cluster"
  cluster_version = "1.28"

  vpc_id                   = "vpc-12345678"
  subnet_ids               = ["subnet-12345678", "subnet-87654321", "subnet-11111111"]
  control_plane_subnet_ids = ["subnet-12345678", "subnet-87654321"]

  # Cluster endpoint configuration
  cluster_endpoint_private_access      = true
  cluster_endpoint_public_access       = false
  cluster_endpoint_public_access_cidrs = []

  # Enable comprehensive logging
  cluster_enabled_log_types              = ["audit", "api", "authenticator", "controllerManager", "scheduler"]
  cloudwatch_log_group_retention_in_days = 30

  # Multiple node groups
  eks_managed_node_groups = {
    general = {
      name           = "general-purpose"
      instance_types = ["t3.medium"]
      min_size       = 2
      max_size       = 10
      desired_size   = 3

      labels = {
        NodeGroup = "general"
      }
    }

    compute = {
      name           = "compute-intensive"
      instance_types = ["c5.large", "c5.xlarge"]
      min_size       = 0
      max_size       = 20
      desired_size   = 0

      labels = {
        NodeGroup    = "compute"
        WorkloadType = "compute-intensive"
      }

      taints = [
        {
          key    = "compute-intensive"
          value  = "true"
          effect = "NO_SCHEDULE"
        }
      ]
    }
  }

  # Encryption configuration
  cluster_encryption_config = [
    {
      provider_key_arn = "arn:aws:kms:us-west-2:123456789012:key/12345678-1234-1234-1234-123456789012"
      resources        = ["secrets"]
    }
  ]

  tags = {
    Environment = "production"
    Project     = "critical-workload"
    Owner       = "platform-team"
  }
}
```

## Requirements

| Name      | Version |
| --------- | ------- |
| terraform | >= 1.3  |
| aws       | >= 5.0  |
| tls       | >= 3.0  |
| cloudinit | >= 2.0  |

## Providers

| Name | Version |
| ---- | ------- |
| aws  | >= 5.0  |

## Modules

| Name | Source                        | Version |
| ---- | ----------------------------- | ------- |
| eks  | terraform-aws-modules/eks/aws | ~> 20.0 |

## Resources

| Name                                                                                                                                                         | Type        |
| ------------------------------------------------------------------------------------------------------------------------------------------------------------ | ----------- |
| [aws_security_group_rule.cluster_ingress_workstation_https](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group_rule) | resource    |
| [aws_eks_cluster_auth.cluster](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/eks_cluster_auth)                              | data source |

## Inputs

| Name                                     | Description                                                                                            | Type                  | Default                             | Required |
| ---------------------------------------- | ------------------------------------------------------------------------------------------------------ | --------------------- | ----------------------------------- | :------: |
| cluster_name                             | Name of the EKS cluster                                                                                | `string`              | n/a                                 |   yes    |
| vpc_id                                   | ID of the VPC where to create security group                                                           | `string`              | n/a                                 |   yes    |
| subnet_ids                               | A list of subnet IDs where the EKS cluster (ENIs) will be provisioned along with the nodes/node groups | `list(string)`        | n/a                                 |   yes    |
| cluster_version                          | Kubernetes `<major>.<minor>` version to use for the EKS cluster                                        | `string`              | `"1.28"`                            |    no    |
| enable_ipv6                              | Enable IPv6 support for the EKS cluster                                                                | `bool`                | `false`                             |    no    |
| control_plane_subnet_ids                 | A list of subnet IDs where the EKS cluster control plane (ENIs) will be provisioned                    | `list(string)`        | `[]`                                |    no    |
| cluster_endpoint_private_access          | Indicates whether or not the Amazon EKS private API server endpoint is enabled                         | `bool`                | `true`                              |    no    |
| cluster_endpoint_public_access           | Indicates whether or not the Amazon EKS public API server endpoint is enabled                          | `bool`                | `true`                              |    no    |
| cluster_endpoint_public_access_cidrs     | List of CIDR blocks which can access the Amazon EKS public API server endpoint                         | `list(string)`        | `["0.0.0.0/0"]`                     |    no    |
| eks_managed_node_groups                  | Map of EKS managed node group definitions to create                                                    | `any`                 | `{}`                                |    no    |
| node_group_ami_type                      | Type of Amazon Machine Image (AMI) associated with the EKS Node Group                                  | `string`              | `"AL2_x86_64"`                      |    no    |
| node_group_instance_types                | Set of instance types associated with the EKS Node Group                                               | `list(string)`        | `["t3.medium"]`                     |    no    |
| node_group_disk_size                     | Disk size in GiB for EKS managed node groups                                                           | `number`              | `20`                                |    no    |
| cluster_addons_most_recent               | Indicates whether to use the most recent addon version                                                 | `bool`                | `true`                              |    no    |
| create_cluster_security_group            | Determines if a security group is created for the cluster                                              | `bool`                | `true`                              |    no    |
| create_node_security_group               | Determines whether to create a security group for the node groups                                      | `bool`                | `true`                              |    no    |
| create_cluster_iam_role                  | Determines whether a an IAM role is created or to use an existing IAM role                             | `bool`                | `true`                              |    no    |
| enable_irsa                              | Determines whether to create an OpenID Connect Provider for EKS to enable IRSA                         | `bool`                | `true`                              |    no    |
| enable_cluster_creator_admin_permissions | Indicates whether or not to add the cluster creator as an administrator via access entry               | `bool`                | `true`                              |    no    |
| cluster_enabled_log_types                | A list of the desired control plane logs to enable                                                     | `list(string)`        | `["audit", "api", "authenticator"]` |    no    |
| cloudwatch_log_group_retention_in_days   | Number of days to retain log events                                                                    | `number`              | `90`                                |    no    |
| cluster_encryption_config                | Configuration block with encryption configuration for the cluster                                      | `list(object({...}))` | `[]`                                |    no    |
| tags                                     | A map of tags to add to all resources                                                                  | `map(string)`         | `{}`                                |    no    |

## Outputs

| Name                                            | Description                                                                  |
| ----------------------------------------------- | ---------------------------------------------------------------------------- |
| cluster_arn                                     | The Amazon Resource Name (ARN) of the cluster                                |
| cluster_certificate_authority_data              | Base64 encoded certificate data required to communicate with the cluster     |
| cluster_endpoint                                | Endpoint for your Kubernetes API server                                      |
| cluster_id                                      | The ID of the EKS cluster                                                    |
| cluster_name                                    | The name of the EKS cluster                                                  |
| cluster_oidc_issuer_url                         | The URL on the EKS cluster for the OpenID Connect identity provider          |
| cluster_version                                 | The Kubernetes version for the EKS cluster                                   |
| cluster_platform_version                        | Platform version for the EKS cluster                                         |
| cluster_status                                  | Status of the EKS cluster                                                    |
| cluster_primary_security_group_id               | Cluster security group that was created by Amazon EKS for the cluster        |
| cluster_service_cidr                            | The CIDR block that Kubernetes service IP addresses are assigned from        |
| cluster_ip_family                               | The IP family used to assign Kubernetes service IP addresses                 |
| cluster_security_group_arn                      | Amazon Resource Name (ARN) of the cluster security group                     |
| cluster_security_group_id                       | ID of the cluster security group                                             |
| node_security_group_arn                         | Amazon Resource Name (ARN) of the node shared security group                 |
| node_security_group_id                          | ID of the node shared security group                                         |
| oidc_provider                                   | The OpenID Connect identity provider (issuer URL without leading `https://`) |
| oidc_provider_arn                               | The ARN of the OIDC Provider if `enable_irsa = true`                         |
| cluster_iam_role_name                           | IAM role name associated with EKS cluster                                    |
| cluster_iam_role_arn                            | IAM role ARN associated with EKS cluster                                     |
| cluster_iam_role_unique_id                      | Stable and unique string identifying the IAM role                            |
| eks_managed_node_groups                         | Map of attribute maps for all EKS managed node groups created                |
| eks_managed_node_groups_autoscaling_group_names | List of the autoscaling group names created by EKS managed node groups       |
| cloudwatch_log_group_name                       | Name of cloudwatch log group created                                         |
| cloudwatch_log_group_arn                        | Arn of cloudwatch log group created                                          |
| cluster_addons                                  | Map of attribute maps for all EKS cluster addons enabled                     |
| access_entries                                  | Map of access entries created and their attributes                           |
| kubectl_config                                  | kubectl config as generated by the module                                    |

## IPv6 Support

This module supports IPv6 networking for EKS clusters. To enable IPv6:

1. Set `enable_ipv6 = true`
2. Ensure your VPC and subnets support IPv6
3. Optionally specify `cluster_service_ipv6_cidr` for custom service CIDR

### IPv6 Considerations

- Your VPC must have an IPv6 CIDR block assigned
- Subnets must have IPv6 CIDR blocks
- Security group rules may need to account for IPv6 traffic
- Some AWS services and third-party tools may have limited IPv6 support

## Security Groups

The module creates two security groups by default:

1. **Cluster Security Group**: Controls access to the EKS cluster API server
2. **Node Security Group**: Controls traffic between nodes and pods

You can customize these security groups using the `*_security_group_additional_rules` variables.

## IAM and IRSA

The module supports IAM Roles for Service Accounts (IRSA) by default, enabling fine-grained IAM permissions for Kubernetes workloads. The OIDC provider is automatically created and configured.

## Cluster Addons

The following addons are automatically configured:

- **CoreDNS**: DNS resolution for the cluster
- **kube-proxy**: Network proxy for Kubernetes services
- **VPC CNI**: AWS VPC networking for pods
- **EBS CSI Driver**: Persistent volume support using Amazon EBS

## Node Groups

The module supports multiple EKS managed node groups with different configurations:

- Instance types and sizes
- Auto Scaling configuration
- Kubernetes labels and taints
- Launch template customization
- Remote access configuration

## Logging

EKS control plane logs can be sent to CloudWatch Logs. Configure which log types to enable using `cluster_enabled_log_types`.

Available log types:

- `api`: API server logs
- `audit`: Audit logs
- `authenticator`: Authenticator logs
- `controllerManager`: Controller manager logs
- `scheduler`: Scheduler logs

## Encryption

The module supports encrypting Kubernetes secrets at rest using AWS KMS. Configure encryption using the `cluster_encryption_config` variable.

## Examples

See the `terraform.tfvars.example` file for comprehensive configuration examples.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests if applicable
5. Submit a pull request

## License

This module is licensed under the MIT License. See LICENSE file for details.

## Support

For issues and questions:

1. Check the [AWS EKS documentation](https://docs.aws.amazon.com/eks/)
2. Review the [terraform-aws-modules/eks documentation](https://github.com/terraform-aws-modules/terraform-aws-eks)
3. Open an issue in this repository

## Changelog

### v0.0.1

- Initial release
- Support for EKS cluster with IPv4/IPv6
- Managed node groups support
- Comprehensive variable validation
- Full cluster addons configuration
