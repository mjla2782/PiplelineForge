# ──────────────────────────────────────────────
# Azure Networking Module — Variables
# ──────────────────────────────────────────────

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "eastus2"
}

variable "vnet_cidr" {
  description = "CIDR block for the Virtual Network"
  type        = string
  default     = "10.0.0.0/16"
}

variable "enable_flow_logs" {
  description = "Enable NSG Flow Logs with Traffic Analytics"
  type        = bool
  default     = true
}

variable "flow_logs_retention_days" {
  description = "Retention days for NSG Flow Logs"
  type        = number
  default     = 30
}

variable "enable_service_endpoints" {
  description = "Enable Service Endpoints for Storage, SQL, KeyVault, ContainerRegistry"
  type        = bool
  default     = false
}

variable "firewall_private_ip" {
  description = "Private IP of the firewall for forced tunneling (null = no forced tunneling)"
  type        = string
  default     = null
}

variable "tags" {
  description = "Additional tags to apply to all resources"
  type        = map(string)
  default     = {}
}