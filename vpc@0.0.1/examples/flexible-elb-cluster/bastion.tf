# bastion.tf
# Bastion host for accessing private EKS cluster

# IAM role for bastion host
resource "aws_iam_role" "bastion" {
  name_prefix = "flexible-elb-bastion-role-"
  
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name        = "flexible-elb-bastion-role"
    Environment = "test"
    Project     = "eks-flexible-elb"
  }
}

# IAM policy for EKS access
resource "aws_iam_role_policy" "bastion_eks" {
  name_prefix = "bastion-eks-access-"
  role        = aws_iam_role.bastion.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "eks:DescribeCluster",
          "eks:ListClusters",
          "eks:DescribeNodegroup",
          "eks:ListNodegroups",
          "eks:DescribeUpdate",
          "eks:ListUpdates"
        ]
        Resource = "*"
      }
    ]
  })
}

# IAM instance profile
resource "aws_iam_instance_profile" "bastion" {
  name_prefix = "flexible-elb-bastion-profile-"
  role        = aws_iam_role.bastion.name

  tags = {
    Name        = "flexible-elb-bastion-profile"
    Environment = "test"
    Project     = "eks-flexible-elb"
  }
}

# Bastion Security Group
resource "aws_security_group" "bastion" {
  name_prefix = "flexible-elb-bastion-"
  description = "Security group for bastion host"
  vpc_id      = module.vpc.vpc_id

  # SSH ingress
  ingress {
    description = "SSH from internet"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # All outbound traffic
  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "flexible-elb-bastion-sg"
    Environment = "test"
    Project     = "eks-flexible-elb"
  }
}

# Key pair for bastion access
resource "aws_key_pair" "bastion" {
  key_name   = "flexible-elb-bastion-key"
  public_key = var.bastion_public_key

  tags = {
    Name        = "flexible-elb-bastion-key"
    Environment = "test"
    Project     = "eks-flexible-elb"
  }
}

# Bastion host
resource "aws_instance" "bastion" {
  ami                         = data.aws_ami.amazon_linux.id
  instance_type               = "t3.micro"
  key_name                    = aws_key_pair.bastion.key_name
  subnet_id                   = module.vpc.public_subnet_ids[0]
  vpc_security_group_ids      = [aws_security_group.bastion.id]
  associate_public_ip_address = true
  iam_instance_profile        = aws_iam_instance_profile.bastion.name

  user_data = base64encode(<<-EOF
    #!/bin/bash
    yum update -y
    yum install -y curl wget jq
    
    # Install kubectl
    curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
    chmod +x kubectl
    sudo mv kubectl /usr/local/bin/
    
    # Install AWS CLI v2
    curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
    unzip awscliv2.zip
    sudo ./aws/install
    
    # Install helm
    curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
    
    # Create kubectl config directory
    mkdir -p /home/ec2-user/.kube
    chown ec2-user:ec2-user /home/ec2-user/.kube
    
    # Create helper scripts
    cat > /home/ec2-user/setup-kubectl.sh << 'EOL'
#!/bin/bash
aws eks update-kubeconfig --region us-east-2 --name flexible-elb-cluster
kubectl get nodes
EOL
    
    cat > /home/ec2-user/test-ingress.sh << 'EOL'
#!/bin/bash
echo "🔍 Testing Ingress Setup"
echo "======================="
kubectl get ingress --all-namespaces
kubectl get svc --all-namespaces | grep -E "(LoadBalancer|NodePort)"
kubectl get pods -n ingress-nginx
EOL
    
    chmod +x /home/ec2-user/*.sh
    chown ec2-user:ec2-user /home/ec2-user/*.sh
    
    echo "Bastion host ready for flexible ELB testing!"
  EOF
  )

  tags = {
    Name        = "flexible-elb-bastion"
    Environment = "test"
    Project     = "eks-flexible-elb"
  }
}

# Data source for Amazon Linux AMI
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}
