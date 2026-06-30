# ──────────────────────────────────────────────
# Azure Compute Module (VMSS) — Variables
# ──────────────────────────────────────────────

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group (from networking module)"
  type        = string
}

variable "subnet_ids" {
  description = "List of subnet IDs for the VMSS"
  type        = list(string)
}

variable "vm_sku" {
  description = "Azure VM SKU for scale set instances"
  type        = string
  default     = "Standard_DS2_v2"
}

variable "vmss_instance_count" {
  description = "Initial number of VMSS instances"
  type        = number
  default     = 2
}

variable "admin_username" {
  description = "Admin username for VMSS instances"
  type        = string
  default     = "azureuser"
}

variable "admin_password" {
  description = "Admin password for VMSS instances (when disable_password_auth = false)"
  type        = string
  default     = null
  sensitive   = true
}

variable "disable_password_auth" {
  description = "Disable password authentication (use SSH keys)"
  type        = bool
  default     = true
}

variable "admin_ssh_public_key" {
  description = "SSH public key for admin access"
  type        = string
  default     = null
}

variable "enable_zonal" {
  description = "Deploy across availability zones"
  type        = bool
  default     = true
}

variable "zones" {
  description = "Availability zones to deploy across"
  type        = list(string)
  default     = ["1", "2", "3"]
}

variable "single_placement_group" {
  description = "Use a single placement group (limits scaling to 100 VMs)"
  type        = bool
  default     = false
}

variable "overprovision" {
  description = "Overprovision VMs during rolling upgrades"
  type        = bool
  default     = true
}

# Image configuration
variable "image_publisher" {
  description = "Publisher for the VM image"
  type        = string
  default     = "Canonical"
}

variable "image_offer" {
  description = "Offer for the VM image"
  type        = string
  default     = "ubuntu-server"
}

variable "image_sku" {
  description = "SKU for the VM image"
  type        = string
  default     = "22_04-lts-gen2"
}

variable "image_version" {
  description = "Version of the VM image"
  type        = string
  default     = "latest"
}

# Disk configuration
variable "os_disk_type" {
  description = "OS disk storage account type"
  type        = string
  default     = "Premium_LRS"
}

variable "os_disk_size_gb" {
  description = "OS disk size in GB"
  type        = number
  default     = 30
}

# Health probe
variable "create_health_probe" {
  description = "Create a load balancer with health probe for the VMSS"
  type        = bool
  default     = true
}

variable "health_probe_protocol" {
  description = "Protocol for the health probe (Tcp or Http)"
  type        = string
  default     = "Http"
}

variable "health_probe_port" {
  description = "Port for the health probe"
  type        = number
  default     = 80
}

variable "health_probe_request_path" {
  description = "Request path for HTTP health probe"
  type        = string
  default     = "/health"
}

variable "health_probe_interval" {
  description = "Interval between health probes (seconds)"
  type        = number
  default     = 15
}

variable "health_probe_unhealthy_threshold" {
  description = "Number of failed probes to mark instance unhealthy"
  type        = number
  default     = 2
}

# Autoscale
variable "enable_autoscale" {
  description = "Enable CPU-based autoscale rules"
  type        = bool
  default     = true
}

variable "autoscale_default_capacity" {
  description = "Default capacity for autoscale"
  type        = number
  default     = 2
}

variable "autoscale_minimum_capacity" {
  description = "Minimum capacity for autoscale"
  type        = number
  default     = 1
}

variable "autoscale_maximum_capacity" {
  description = "Maximum capacity for autoscale"
  type        = number
  default     = 6
}

variable "autoscale_cpu_threshold_high" {
  description = "CPU threshold (%) to trigger scale-out"
  type        = number
  default     = 75
}

variable "autoscale_cpu_threshold_low" {
  description = "CPU threshold (%) to trigger scale-in"
  type        = number
  default     = 25
}

# Boot diagnostics
variable "boot_diagnostics_storage_uri" {
  description = "Storage account URI for boot diagnostics"
  type        = string
  default     = null
}

# Custom data
variable "custom_data" {
  description = "Custom data / cloud-init script for VMSS instances"
  type        = string
  default     = ""
}

variable "tags" {
  description = "Additional tags to apply to all resources"
  type        = map(string)
  default     = {}
}