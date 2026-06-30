# Dev environment — GCP
# Wires together networking and compute modules

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "dev"
}

variable "region" {
  description = "GCP region"
  type        = string
  default     = "us-central1"
}

variable "project_id" {
  description = "GCP project ID"
  type        = string
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "machine_type" {
  type    = string
  default = "e2-small"
}

variable "mig_target_size" {
  type    = number
  default = 2
}

variable "autoscaler_min_replicas" {
  type    = number
  default = 2
}

variable "autoscaler_max_replicas" {
  type    = number
  default = 6
}

# ── Networking ────────────────────────────────
module "networking" {
  source = "../../../modules/gcp/networking"

  environment    = var.environment
  region         = var.region
  vpc_cidr       = var.vpc_cidr

  public_subnet_cidr   = "10.0.1.0/24"
  private_subnet_cidr  = "10.0.10.0/24"
  database_subnet_cidr = "10.0.20.0/24"
  enable_nat_logs      = true

  tags = {
    Environment = var.environment
    CostCenter  = "dev"
  }
}

# ── Compute ───────────────────────────────────
module "compute" {
  source = "../../../modules/gcp/compute/gce"

  environment = var.environment
  region      = var.region
  vpc_id      = module.networking.vpc_id
  subnet_ids  = module.networking.private_subnet_ids

  machine_type            = var.machine_type
  mig_target_size         = var.mig_target_size
  autoscaler_min_replicas = var.autoscaler_min_replicas
  autoscaler_max_replicas = var.autoscaler_max_replicas

  distribution_policy_zones = ["${var.region}-a", "${var.region}-b"]

  metadata = {
    environment  = var.environment
    startup-script = <<-SCRIPT
      #!/bin/bash
      apt-get update
      apt-get install -y nginx
      systemctl enable nginx
      systemctl start nginx
      echo "<h1>${var.environment} - GCP</h1>" > /var/www/html/index.html
    SCRIPT
  }

  tags = {
    Environment = var.environment
    CostCenter  = "dev"
  }
}