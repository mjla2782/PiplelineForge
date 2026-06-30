terraform {
  required_version = ">= 1.8"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
}

# ──────────────────────────────────────────────
# Azure Compute Module — Virtual Machine Scale Set
# VMSS with custom image, health probe, autoscale
# settings, and diagnostics
# ──────────────────────────────────────────────

locals {
  common_tags = merge(var.tags, {
    Environment = var.environment
    ManagedBy   = "terraform"
    Module      = "azure/compute/vmss"
  })
}

data "azurerm_resource_group" "this" {
  name = var.resource_group_name
}

# ─── Application Security Group ───────────────
resource "azurerm_application_security_group" "this" {
  name                = "${var.environment}-vmss-asg"
  location            = data.azurerm_resource_group.this.location
  resource_group_name = data.azurerm_resource_group.this.name

  tags = local.common_tags
}

# ─── Virtual Machine Scale Set ────────────────
resource "azurerm_linux_virtual_machine_scale_set" "this" {
  name                            = "${var.environment}-vmss"
  location                        = data.azurerm_resource_group.this.location
  resource_group_name             = data.azurerm_resource_group.this.name
  sku                             = var.vm_sku
  instances                       = var.vmss_instance_count
  admin_username                  = var.admin_username
  admin_password                  = var.admin_password
  disable_password_authentication = var.disable_password_auth
  zones                           = var.enable_zonal ? var.zones : null
  single_placement_group          = var.single_placement_group
  overprovision                   = var.overprovision
  upgrade_mode                    = "Automatic"
  health_probe_id                 = var.create_health_probe ? azurerm_lb_probe.this[0].id : null

  source_image_reference {
    publisher = var.image_publisher
    offer     = var.image_offer
    sku       = var.image_sku
    version   = var.image_version
  }

  os_disk {
    storage_account_type = var.os_disk_type
    caching              = "ReadWrite"
    disk_size_gb         = var.os_disk_size_gb
  }

  dynamic "admin_ssh_key" {
    for_each = var.admin_ssh_public_key != null ? [1] : []
    content {
      username   = var.admin_username
      public_key = var.admin_ssh_public_key
    }
  }

  network_interface {
    name    = "${var.environment}-vmss-nic"
    primary = true

    ip_configuration {
      name      = "${var.environment}-vmss-ipconfig"
      primary   = true
      subnet_id = var.subnet_ids[0]

      application_security_group_ids = [azurerm_application_security_group.this.id]

      load_balancer_backend_address_pool_ids = var.create_health_probe
        ? [azurerm_lb_backend_address_pool.this[0].id]
        : []

      load_balancer_inbound_nat_rules_ids = []
    }
  }

  boot_diagnostics {
    storage_account_uri = var.boot_diagnostics_storage_uri
  }

  custom_data = base64encode(var.custom_data)

  tags = local.common_tags
}

# ─── Load Balancer (for health probe) ─────────
resource "azurerm_lb" "this" {
  count = var.create_health_probe ? 1 : 0

  name                = "${var.environment}-vmss-lb"
  location            = data.azurerm_resource_group.this.location
  resource_group_name = data.azurerm_resource_group.this.name
  sku                 = "Standard"

  frontend_ip_configuration {
    name                 = "${var.environment}-vmss-lb-frontend"
    public_ip_address_id = azurerm_public_ip.lb[0].id
  }

  tags = local.common_tags
}

resource "azurerm_public_ip" "lb" {
  count = var.create_health_probe ? 1 : 0

  name                = "${var.environment}-vmss-lb-pip"
  location            = data.azurerm_resource_group.this.location
  resource_group_name = data.azurerm_resource_group.this.name
  allocation_method   = "Static"
  sku                 = "Standard"

  tags = local.common_tags
}

resource "azurerm_lb_backend_address_pool" "this" {
  count = var.create_health_probe ? 1 : 0

  name            = "${var.environment}-vmss-bepool"
  loadbalancer_id = azurerm_lb.this[0].id
}

resource "azurerm_lb_probe" "this" {
  count = var.create_health_probe ? 1 : 0

  name            = "${var.environment}-vmss-health-probe"
  loadbalancer_id = azurerm_lb.this[0].id
  protocol        = var.health_probe_protocol
  port            = var.health_probe_port
  request_path    = var.health_probe_request_path
  interval_in_seconds = var.health_probe_interval
  number_of_probes    = var.health_probe_unhealthy_threshold
}

resource "azurerm_lb_rule" "http" {
  count = var.create_health_probe ? 1 : 0

  name                           = "${var.environment}-vmss-lb-rule-http"
  loadbalancer_id                = azurerm_lb.this[0].id
  frontend_ip_configuration_name = azurerm_lb.this[0].frontend_ip_configuration[0].name
  protocol                       = "Tcp"
  frontend_port                  = 80
  backend_port                   = 80
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.this[0].id]
  probe_id                       = azurerm_lb_probe.this[0].id
}

# ─── Autoscale Settings ──────────────────────
resource "azurerm_monitor_autoscale_setting" "this" {
  count = var.enable_autoscale ? 1 : 0

  name                = "${var.environment}-vmss-autoscale"
  location            = data.azurerm_resource_group.this.location
  resource_group_name = data.azurerm_resource_group.this.name
  target_resource_id  = azurerm_linux_virtual_machine_scale_set.this.id
  enabled             = true

  profile {
    name = "default"

    capacity {
      default = var.autoscale_default_capacity
      minimum = var.autoscale_minimum_capacity
      maximum = var.autoscale_maximum_capacity
    }

    rule {
      metric_trigger {
        metric_name        = "Percentage CPU"
        metric_resource_id = azurerm_linux_virtual_machine_scale_set.this.id
        time_grain         = "PT1M"
        statistic          = "Average"
        time_window        = "PT5M"
        time_aggregation   = "Average"
        operator           = "GreaterThan"
        threshold          = var.autoscale_cpu_threshold_high
      }

      scale_action {
        direction = "Increase"
        type      = "ChangeCount"
        value     = "1"
        cooldown  = "PT5M"
      }
    }

    rule {
      metric_trigger {
        metric_name        = "Percentage CPU"
        metric_resource_id = azurerm_linux_virtual_machine_scale_set.this.id
        time_grain         = "PT1M"
        statistic          = "Average"
        time_window        = "PT10M"
        time_aggregation   = "Average"
        operator           = "LessThan"
        threshold          = var.autoscale_cpu_threshold_low
      }

      scale_action {
        direction = "Decrease"
        type      = "ChangeCount"
        value     = "1"
        cooldown  = "PT10M"
      }
    }
  }

  tags = local.common_tags
}