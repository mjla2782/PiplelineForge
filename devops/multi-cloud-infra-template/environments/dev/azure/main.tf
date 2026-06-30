# Dev environment — Azure
# Wires together networking and compute (VMSS) modules

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "dev"
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "eastus2"
}

variable "vnet_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "vm_sku" {
  type    = string
  default = "Standard_DS2_v2"
}

variable "vmss_instance_count" {
  type    = number
  default = 2
}

variable "enable_autoscale" {
  type    = bool
  default = true
}

variable "autoscale_minimum_capacity" {
  type    = number
  default = 1
}

variable "autoscale_maximum_capacity" {
  type    = number
  default = 4
}

# ── Networking ────────────────────────────────
module "networking" {
  source = "../../../modules/azure/networking"

  environment         = var.environment
  location            = var.location
  vnet_cidr           = var.vnet_cidr
  enable_flow_logs    = true
  enable_service_endpoints = false

  tags = {
    Environment = var.environment
    CostCenter  = "dev"
  }
}

# ── Compute (VMSS) ────────────────────────────
module "compute" {
  source = "../../../modules/azure/compute/vmss"

  environment        = var.environment
  resource_group_name = module.networking.resource_group_name
  subnet_ids         = module.networking.private_subnet_ids

  vm_sku                   = var.vm_sku
  vmss_instance_count      = var.vmss_instance_count
  enable_autoscale         = var.enable_autoscale
  autoscale_minimum_capacity = var.autoscale_minimum_capacity
  autoscale_maximum_capacity = var.autoscale_maximum_capacity

  admin_username = "azureuser"
  admin_ssh_public_key = var.admin_ssh_public_key

  custom_data = <<-SCRIPT
    #cloud-config
    package_update: true
    packages:
      - nginx
    runcmd:
      - systemctl enable nginx
      - systemctl start nginx
      - echo "<h1>${var.environment} - Azure</h1>" > /var/www/html/index.html
      - echo "<h2>VMSS - PipelineForge</h2>" >> /var/www/html/index.html
  SCRIPT

  tags = {
    Environment = var.environment
    CostCenter  = "dev"
  }
}