# Dev environment — main Terraform configuration
# Wires together networking, compute, and global modules

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "dev"
}

variable "region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "az_count" {
  type    = number
  default = 2
}

variable "single_nat_gateway" {
  type    = bool
  default = true
}

variable "enable_flow_logs" {
  type    = bool
  default = true
}

variable "enable_vpc_endpoints" {
  type    = bool
  default = false
}

variable "instance_type" {
  type    = string
  default = "t3.medium"
}

variable "asg_min_size" {
  type    = number
  default = 1
}

variable "asg_max_size" {
  type    = number
  default = 3
}

variable "asg_desired_capacity" {
  type    = number
  default = 1
}

# ── Data sources ──────────────────────────────
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }
}

# ── Networking ────────────────────────────────
module "networking" {
  source = "../../../modules/aws/networking"

  environment           = var.environment
  region                = var.region
  vpc_cidr              = var.vpc_cidr
  az_count              = var.az_count
  single_nat_gateway    = var.single_nat_gateway
  enable_flow_logs      = var.enable_flow_logs
  enable_vpc_endpoints  = var.enable_vpc_endpoints

  tags = {
    Environment = var.environment
    CostCenter  = "dev"
  }
}

# ── Compute ───────────────────────────────────
module "compute" {
  source = "../../../modules/aws/compute/ec2"

  environment       = var.environment
  vpc_id            = module.networking.vpc_id
  subnet_ids        = module.networking.private_subnet_ids
  instance_name     = "app"
  ami_id            = data.aws_ami.amazon_linux.id
  instance_type     = var.instance_type
  asg_min_size      = var.asg_min_size
  asg_max_size      = var.asg_max_size
  asg_desired_capacity = var.asg_desired_capacity

  allowed_ingress_rules = [
    {
      description = "SSH from VPC"
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      cidr_blocks = [var.vpc_cidr]
    },
    {
      description = "HTTP from everywhere"
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    },
    {
      description = "HTTPS from everywhere"
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  ]

  tags = {
    Environment = var.environment
    CostCenter  = "dev"
  }
}