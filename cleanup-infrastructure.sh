#!/bin/bash
# cleanup-infrastructure.sh
# Complete cleanup of AWS infrastructure

set -e

REGION="us-east-2"
CLUSTER_NAME="flexible-elb-cluster"

echo "🗑️  Starting complete infrastructure cleanup..."
echo "Region: $REGION"
echo "Cluster: $CLUSTER_NAME"
echo "=========================================="

# Function to wait for resource deletion
wait_for_deletion() {
    local resource_type="$1"
    local resource_name="$2"
    local check_command="$3"
    
    echo "⏳ Waiting for $resource_type '$resource_name' to be deleted..."
    while $check_command > /dev/null 2>&1; do
        echo "   Still deleting..."
        sleep 30
    done
    echo "✅ $resource_type '$resource_name' deleted successfully"
}

# 1. Delete EKS Node Groups first
echo "🔍 Checking for EKS node groups..."
NODE_GROUPS=$(aws eks list-nodegroups --region $REGION --cluster-name $CLUSTER_NAME --query 'nodegroups[]' --output text 2>/dev/null || echo "")

if [ ! -z "$NODE_GROUPS" ]; then
    for nodegroup in $NODE_GROUPS; do
        echo "🗑️  Deleting node group: $nodegroup"
        aws eks delete-nodegroup --region $REGION --cluster-name $CLUSTER_NAME --nodegroup-name $nodegroup || echo "Node group already deleted or error occurred"
        
        # Wait for node group deletion
        wait_for_deletion "Node group" "$nodegroup" "aws eks describe-nodegroup --region $REGION --cluster-name $CLUSTER_NAME --nodegroup-name $nodegroup"
    done
else
    echo "✅ No node groups found"
fi

# 2. Delete EKS Cluster
echo "🗑️  Deleting EKS cluster: $CLUSTER_NAME"
aws eks delete-cluster --region $REGION --name $CLUSTER_NAME || echo "Cluster already deleted or error occurred"

# Wait for cluster deletion
wait_for_deletion "EKS cluster" "$CLUSTER_NAME" "aws eks describe-cluster --region $REGION --name $CLUSTER_NAME"

# 3. Delete Load Balancers
echo "🔍 Checking for Load Balancers..."
LB_ARNS=$(aws elbv2 describe-load-balancers --region $REGION --query 'LoadBalancers[?contains(LoadBalancerName, `flexible-elb`) || contains(LoadBalancerName, `main`)].LoadBalancerArn' --output text 2>/dev/null || echo "")

if [ ! -z "$LB_ARNS" ]; then
    for lb_arn in $LB_ARNS; do
        echo "🗑️  Deleting Load Balancer: $lb_arn"
        aws elbv2 delete-load-balancer --region $REGION --load-balancer-arn $lb_arn || echo "Load balancer already deleted"
    done
else
    echo "✅ No load balancers found"
fi

# 4. Delete Target Groups
echo "🔍 Checking for Target Groups..."
TG_ARNS=$(aws elbv2 describe-target-groups --region $REGION --query 'TargetGroups[?contains(TargetGroupName, `flexible-elb`) || contains(TargetGroupName, `ipv4`) || contains(TargetGroupName, `ipv6`)].TargetGroupArn' --output text 2>/dev/null || echo "")

if [ ! -z "$TG_ARNS" ]; then
    for tg_arn in $TG_ARNS; do
        echo "🗑️  Deleting Target Group: $tg_arn"
        aws elbv2 delete-target-group --region $REGION --target-group-arn $tg_arn || echo "Target group already deleted"
    done
else
    echo "✅ No target groups found"
fi

# 5. Delete Security Groups (except default)
echo "🔍 Checking for Security Groups..."
SG_IDS=$(aws ec2 describe-security-groups --region $REGION --query 'SecurityGroups[?contains(GroupName, `flexible-elb`) || contains(GroupName, `bastion`) || contains(GroupName, `alb`)].GroupId' --output text 2>/dev/null || echo "")

if [ ! -z "$SG_IDS" ]; then
    for sg_id in $SG_IDS; do
        echo "🗑️  Deleting Security Group: $sg_id"
        aws ec2 delete-security-group --region $REGION --group-id $sg_id || echo "Security group already deleted or has dependencies"
    done
else
    echo "✅ No custom security groups found"
fi

# 6. Delete EC2 Instances (bastion)
echo "🔍 Checking for EC2 instances..."
INSTANCE_IDS=$(aws ec2 describe-instances --region $REGION --query 'Reservations[].Instances[?State.Name==`running` && contains(Tags[?Key==`Name`].Value[], `bastion`)].InstanceId' --output text 2>/dev/null || echo "")

if [ ! -z "$INSTANCE_IDS" ]; then
    for instance_id in $INSTANCE_IDS; do
        echo "🗑️  Terminating EC2 instance: $instance_id"
        aws ec2 terminate-instances --region $REGION --instance-ids $instance_id || echo "Instance already terminated"
    done
else
    echo "✅ No bastion instances found"
fi

# 7. Delete Key Pairs
echo "🔍 Checking for Key Pairs..."
KEY_PAIRS=$(aws ec2 describe-key-pairs --region $REGION --query 'KeyPairs[?contains(KeyName, `flexible-elb`) || contains(KeyName, `bastion`)].KeyName' --output text 2>/dev/null || echo "")

if [ ! -z "$KEY_PAIRS" ]; then
    for key_name in $KEY_PAIRS; do
        echo "🗑️  Deleting Key Pair: $key_name"
        aws ec2 delete-key-pair --region $REGION --key-name $key_name || echo "Key pair already deleted"
    done
else
    echo "✅ No key pairs found"
fi

# 8. Delete IAM Roles and Policies
echo "🔍 Checking for IAM roles..."
IAM_ROLES=$(aws iam list-roles --query 'Roles[?contains(RoleName, `flexible-elb`) || contains(RoleName, `bastion`) || contains(RoleName, `main_nodes`)].RoleName' --output text 2>/dev/null || echo "")

if [ ! -z "$IAM_ROLES" ]; then
    for role_name in $IAM_ROLES; do
        echo "🗑️  Detaching policies from role: $role_name"
        # Detach managed policies
        aws iam list-attached-role-policies --role-name $role_name --query 'AttachedPolicies[].PolicyArn' --output text | tr '\t' '\n' | while read policy_arn; do
            if [ ! -z "$policy_arn" ]; then
                aws iam detach-role-policy --role-name $role_name --policy-arn $policy_arn || echo "Policy already detached"
            fi
        done
        
        # Delete inline policies
        aws iam list-role-policies --role-name $role_name --query 'PolicyNames[]' --output text | tr '\t' '\n' | while read policy_name; do
            if [ ! -z "$policy_name" ]; then
                aws iam delete-role-policy --role-name $role_name --policy-name $policy_name || echo "Inline policy already deleted"
            fi
        done
        
        # Delete instance profiles
        aws iam list-instance-profiles-for-role --role-name $role_name --query 'InstanceProfiles[].InstanceProfileName' --output text | tr '\t' '\n' | while read profile_name; do
            if [ ! -z "$profile_name" ]; then
                aws iam remove-role-from-instance-profile --instance-profile-name $profile_name --role-name $role_name || echo "Role already removed from profile"
                aws iam delete-instance-profile --instance-profile-name $profile_name || echo "Instance profile already deleted"
            fi
        done
        
        echo "🗑️  Deleting IAM role: $role_name"
        aws iam delete-role --role-name $role_name || echo "Role already deleted"
    done
else
    echo "✅ No IAM roles found"
fi

# 9. Delete VPC and related resources
echo "🔍 Checking for VPC..."
VPC_ID=$(aws ec2 describe-vpcs --region $REGION --query 'Vpcs[?contains(Tags[?Key==`Name`].Value[], `eks-flexible-elb-vpc`)].VpcId' --output text 2>/dev/null || echo "")

if [ ! -z "$VPC_ID" ] && [ "$VPC_ID" != "None" ]; then
    echo "🗑️  Found VPC: $VPC_ID"
    
    # Delete NAT Gateways
    NAT_GW_IDS=$(aws ec2 describe-nat-gateways --region $REGION --filter "Name=vpc-id,Values=$VPC_ID" --query 'NatGateways[?State==`available`].NatGatewayId' --output text || echo "")
    for nat_id in $NAT_GW_IDS; do
        if [ ! -z "$nat_id" ]; then
            echo "🗑️  Deleting NAT Gateway: $nat_id"
            aws ec2 delete-nat-gateway --region $REGION --nat-gateway-id $nat_id || echo "NAT Gateway already deleted"
        fi
    done
    
    # Wait a bit for NAT gateways to delete
    sleep 30
    
    # Delete Internet Gateway
    IGW_ID=$(aws ec2 describe-internet-gateways --region $REGION --filters "Name=attachment.vpc-id,Values=$VPC_ID" --query 'InternetGateways[].InternetGatewayId' --output text || echo "")
    if [ ! -z "$IGW_ID" ]; then
        echo "🗑️  Detaching and deleting Internet Gateway: $IGW_ID"
        aws ec2 detach-internet-gateway --region $REGION --internet-gateway-id $IGW_ID --vpc-id $VPC_ID || echo "IGW already detached"
        aws ec2 delete-internet-gateway --region $REGION --internet-gateway-id $IGW_ID || echo "IGW already deleted"
    fi
    
    # Delete Subnets
    SUBNET_IDS=$(aws ec2 describe-subnets --region $REGION --filters "Name=vpc-id,Values=$VPC_ID" --query 'Subnets[].SubnetId' --output text || echo "")
    for subnet_id in $SUBNET_IDS; do
        if [ ! -z "$subnet_id" ]; then
            echo "🗑️  Deleting Subnet: $subnet_id"
            aws ec2 delete-subnet --region $REGION --subnet-id $subnet_id || echo "Subnet already deleted"
        fi
    done
    
    # Delete Route Tables (except main)
    RT_IDS=$(aws ec2 describe-route-tables --region $REGION --filters "Name=vpc-id,Values=$VPC_ID" --query 'RouteTables[?Associations[0].Main!=`true`].RouteTableId' --output text || echo "")
    for rt_id in $RT_IDS; do
        if [ ! -z "$rt_id" ]; then
            echo "🗑️  Deleting Route Table: $rt_id"
            aws ec2 delete-route-table --region $REGION --route-table-id $rt_id || echo "Route table already deleted"
        fi
    done
    
    # Delete VPC
    echo "🗑️  Deleting VPC: $VPC_ID"
    aws ec2 delete-vpc --region $REGION --vpc-id $VPC_ID || echo "VPC already deleted"
else
    echo "✅ No VPC found"
fi

# 10. Delete CloudWatch Log Groups
echo "🔍 Checking for CloudWatch Log Groups..."
LOG_GROUPS=$(aws logs describe-log-groups --region $REGION --log-group-name-prefix "/aws/eks/$CLUSTER_NAME" --query 'logGroups[].logGroupName' --output text 2>/dev/null || echo "")

if [ ! -z "$LOG_GROUPS" ]; then
    for log_group in $LOG_GROUPS; do
        echo "🗑️  Deleting CloudWatch Log Group: $log_group"
        aws logs delete-log-group --region $REGION --log-group-name $log_group || echo "Log group already deleted"
    done
else
    echo "✅ No CloudWatch log groups found"
fi

# 11. Delete KMS Keys (be careful with this!)
echo "🔍 Checking for KMS keys..."
KMS_KEYS=$(aws kms list-aliases --region $REGION --query 'Aliases[?contains(AliasName, `flexible-elb`) || contains(AliasName, `eks`)].TargetKeyId' --output text 2>/dev/null || echo "")

if [ ! -z "$KMS_KEYS" ]; then
    for key_id in $KMS_KEYS; do
        if [ ! -z "$key_id" ] && [ "$key_id" != "None" ]; then
            echo "🗑️  Scheduling KMS key deletion: $key_id"
            aws kms schedule-key-deletion --region $REGION --key-id $key_id --pending-window-in-days 7 || echo "KMS key already scheduled for deletion"
        fi
    done
else
    echo "✅ No KMS keys found"
fi

echo "=========================================="
echo "🎉 Cleanup script completed!"
echo ""
echo "⚠️  Note: Some resources may take time to fully delete:"
echo "   - EKS Node Groups: 2-5 minutes"
echo "   - EKS Cluster: 5-10 minutes"  
echo "   - NAT Gateways: 1-2 minutes"
echo "   - KMS Keys: 7 days (scheduled deletion)"
echo ""
echo "✅ You can now create fresh infrastructure with Terragrunt!"

