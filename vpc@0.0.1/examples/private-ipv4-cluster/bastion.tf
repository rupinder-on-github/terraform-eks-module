# bastion.tf
# Simple bastion host for private cluster access

# IAM role for bastion host to access EKS
resource "aws_iam_role" "bastion" {
  name_prefix = "private-eks-bastion-role-"
  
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
    Name        = "private-eks-bastion-role"
    Environment = "test"
    Project     = "eks-private-test"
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
  name_prefix = "private-eks-bastion-profile-"
  role        = aws_iam_role.bastion.name

  tags = {
    Name        = "private-eks-bastion-profile"
    Environment = "test"
    Project     = "eks-private-test"
  }
}

# Bastion Security Group
resource "aws_security_group" "bastion" {
  name_prefix = "private-eks-bastion-"
  description = "Security group for bastion host"
  vpc_id      = module.vpc.vpc_id

  # SSH ingress from your IP
  ingress {
    description = "SSH from internet"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]  # Replace with your IP for better security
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
    Name        = "private-eks-bastion-sg"
    Environment = "test"
    Project     = "eks-private-test"
  }
}

# Key pair for bastion access
resource "aws_key_pair" "bastion" {
  key_name   = "private-eks-bastion-key"
  public_key = var.bastion_public_key

  tags = {
    Name        = "private-eks-bastion-key"
    Environment = "test"
    Project     = "eks-private-test"
  }
}

# Bastion host
resource "aws_instance" "bastion" {
  ami                         = data.aws_ami.amazon_linux.id
  instance_type               = "t3.micro"  # Free Tier eligible
  key_name                    = aws_key_pair.bastion.key_name
  subnet_id                   = module.vpc.public_subnet_ids[0]
  vpc_security_group_ids      = [aws_security_group.bastion.id]
  associate_public_ip_address = true
  iam_instance_profile        = aws_iam_instance_profile.bastion.name

  user_data = base64encode(<<-EOF
    #!/bin/bash
    yum update -y
    yum install -y curl wget
    
    # Install kubectl
    curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
    chmod +x kubectl
    sudo mv kubectl /usr/local/bin/
    
    # Install AWS CLI v2
    curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
    unzip awscliv2.zip
    sudo ./aws/install
    
    # Create kubectl config directory
    mkdir -p /home/ec2-user/.kube
    chown ec2-user:ec2-user /home/ec2-user/.kube
    
    echo "Bastion host ready!"
    echo "SSH in and run: aws eks update-kubeconfig --region us-east-2 --name private-ipv4-cluster"
  EOF
  )

  tags = {
    Name        = "private-eks-bastion"
    Environment = "test"
    Project     = "eks-private-test"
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
