# bastion.tf
# Bastion host for secure access to private EKS cluster

# Bastion Security Group
resource "aws_security_group" "bastion" {
  name_prefix = "eks-bastion-"
  description = "Security group for bastion host"
  vpc_id      = module.vpc.vpc_id

  # SSH ingress from your IP
  ingress {
    description = "SSH from your IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]  # Replace with your IP for better security
  }

  # IPv6 SSH ingress
  ingress {
    description      = "SSH from your IPv6"
    from_port        = 22
    to_port          = 22
    protocol         = "tcp"
    ipv6_cidr_blocks = ["::/0"]  # Replace with your IPv6 for better security
  }

  # All outbound traffic
  egress {
    description      = "All outbound traffic"
    from_port        = 0
    to_port          = 0
    protocol         = "-1"
    cidr_blocks      = ["0.0.0.0/0"]
    ipv6_cidr_blocks = ["::/0"]
  }

  tags = {
    Name        = "eks-bastion-sg"
    Environment = "test"
    Project     = "eks-ipv6-test"
    Purpose     = "bastion-access"
  }
}

# Key pair for bastion access
resource "aws_key_pair" "bastion" {
  key_name   = "eks-bastion-key"
  public_key = var.bastion_public_key

  tags = {
    Name        = "eks-bastion-key"
    Environment = "test"
    Project     = "eks-ipv6-test"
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
  ipv6_address_count          = 1  # Assign IPv6 address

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
    
    echo "Bastion host ready! SSH in and run:"
    echo "aws eks update-kubeconfig --region us-east-2 --name test-ipv6-cluster"
  EOF
  )

  tags = {
    Name        = "eks-bastion-host"
    Environment = "test"
    Project     = "eks-ipv6-test"
    Purpose     = "cluster-access"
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
