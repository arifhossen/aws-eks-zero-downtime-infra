
# Security Group for Instances
resource "aws_security_group" "ec2_sg" {
  vpc_id = var.vpc_id

  ingress {
    description = "Allow HTTP from ALB"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Allow HTTPS from ALB"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Allow SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }


  ingress {
    description = "Allow port for developmnet server fastapi run this port"
    from_port   = 8000
    to_port     = 8000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Allow port for deployment webhook"
    from_port   = 9000
    to_port     = 9000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }


  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.organization}_${var.project_name}_ec2_sg_${var.stage}"
  }
}

# Security Group for ALB
resource "aws_security_group" "alb_sg" {
  vpc_id = var.vpc_id

  ingress {
    description = "Allow HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Allow HTTPS"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }


  ingress {
    description = "Allow port for developmnet server fastapi run this port"
    from_port   = 8000
    to_port     = 8000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Allow port for deployment webhook"
    from_port   = 9000
    to_port     = 9000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }



  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.organization}_${var.project_name}_alb_sg_${var.stage}"
  }
}




# Security Group for Bastion Host
resource "aws_security_group" "bastion_sg" {
  name        = "${var.organization}_${var.project_name}_bastion_sg_${var.stage}"
  description = "Allow SSH access from local machine"
  vpc_id      = var.vpc_id

  ingress {
    description = "SSH from local machine"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    # cidr_blocks = ["180.149.232.201/32"] #My local machine ip address...
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.organization}_${var.project_name}_bastion_sg_${var.stage}"
  }
}


# postgreSQL Security Group
resource "aws_security_group" "postgresql_sg" {
  name_prefix = "${var.organization}_${var.project_name}_postgresql_sg_${var.stage}"
  vpc_id      = var.vpc_id


  # Allow PostgreSQL from anywhere (not recommended for production!)
  ingress {
    description = "PostgreSQL from anywhere (all IPs)"
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }


  # Allow PostgreSQL from Bastion Host
  ingress {
    description     = "PostgreSQL from bastion host"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.bastion_sg.id]
  }

  # ✅ Allow PostgreSQL from EC2 instances
  ingress {
    description     = "PostgreSQL from EC2 instances"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.ec2_sg.id]
  }


  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.organization}_${var.project_name}_postgresql_sg_${var.stage}"

  }
}


# Security Group for Lambda ENIs (VPC-attached Lambda)
# Attached to the Lambda ENIs placed in the private subnets. Lambda only
# makes outbound connections (NAT gateway -> internet, DynamoDB, S3, Secrets
# Manager, external APIs), so no ingress rules are required.
resource "aws_security_group" "lambda_sg" {
  name        = "${var.organization}_${var.project_name}_lambda_sg_${var.stage}"
  description = "Egress-only SG for VPC-attached Lambda ENIs"
  vpc_id      = var.vpc_id

  egress {
    description = "Allow all outbound (via NAT gateway)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.organization}_${var.project_name}_lambda_sg_${var.stage}"
  }
}

# Security Group for EKS Cluster (control plane / additional SG)
resource "aws_security_group" "eks_cluster_sg" {
  vpc_id = var.vpc_id

  # HTTPS (443) to the Kubernetes API from the bastion host SG, so the API is
  # reachable from clients that tunnel through the bastion.
  ingress {
    description     = "https-k8s-api-from-bastion"
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    security_groups = [aws_security_group.bastion_sg.id]
  }


  egress {
    from_port        = 0
    to_port          = 0
    protocol         = "-1"
    ipv6_cidr_blocks = ["::/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-eks-cluster-sg-${var.stage}"
    # Added by Karpenter for node/SG discovery; declared here to prevent Terraform from removing it.
    "karpenter.sh/discovery" = "${var.project_name}-eks-${var.stage}"
  }
}
