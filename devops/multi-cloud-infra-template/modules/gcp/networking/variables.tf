variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
}

variable "region" {
  description = "GCP region"
  type        = string
  default     = "us-central1"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC (used for internal firewall rules)"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  description = "CIDR for the public subnet"
  type        = string
  default     = "10.0.1.0/24"
}

variable "private_subnet_cidr" {
  description = "CIDR for the private subnet"
  type        = string
  default     = "10.0.10.0/24"
}

variable "database_subnet_cidr" {
  description = "CIDR for the database subnet"
  type        = string
  default     = "10.0.20.0/24"
}

variable "enable_nat_logs" {
  description = "Enable Cloud NAT logging"
  type        = bool
  default     = true
}

variable "tags" {
  description = "Additional labels to apply to all resources"
  type        = map(string)
  default     = {}
}