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
# Azure AKS Module
# AKS Cluster, Node Pools, Azure AD Integration,
# RBAC, Network Profile (Azure CNI)
# ──────────────────────────────────────────────

locals {
  cluster_name = "${replace(var.environment, "-", "")}aks"
  common_tags = merge(var.tags, {
    Environment = var.environment
    ManagedBy   = "terraform"
    Module      = "azure/compute/aks"
  })
}

data "azurerm_subscription" "current" {}

# ─── Resource Group ───────────────────────────
resource "azurerm_resource_group" "this" {
  name     = "${var.environment}-aks-rg"
  location = var.location

  tags = local.common_tags
}

# ─── AKS Cluster ──────────────────────────────
resource "azurerm_kubernetes_cluster" "this" {
  name                = local.cluster_name
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  dns_prefix          = local.cluster_name
  kubernetes_version  = var.kubernetes_version
  node_resource_group = "${var.environment}-aks-nodes-rg"

  # Default node pool (system pool) — defined inline as required by Azure
  default_node_pool {
    name                = "system"
    vm_size             = var.system_node_pool.vm_size
    node_count          = var.system_node_pool.node_count
    enable_auto_scaling = var.system_node_pool.enable_auto_scaling
    min_count           = var.system_node_pool.min_count
    max_count           = var.system_node_pool.max_count
    vnet_subnet_id      = var.subnet_ids[0]
    os_disk_size_gb     = lookup(var.system_node_pool, "os_disk_size_gb", 50)
    type                = "VirtualMachineScaleSets"
    zones               = var.system_node_pool.zones

    upgrade_settings {
      max_surge = var.system_node_pool.max_surge
    }

    node_labels = merge(local.common_tags, {
      nodepool-type = "system"
    })

    tags = local.common_tags
  }

  # Service principal or managed identity
  dynamic "identity" {
    for_each = var.use_managed_identity ? [1] : []
    content {
      type = "SystemAssigned"
    }
  }

  # RBAC + Azure AD integration
  role_based_access_control_enabled = var.enable_rbac

  dynamic "azure_active_directory_role_based_access_control" {
    for_each = var.enable_azure_ad ? [1] : []
    content {
      managed                = true
      azure_rbac_enabled     = var.azure_rbac_enabled
      tenant_id              = var.azure_ad_tenant_id
      admin_group_object_ids = var.azure_ad_admin_group_ids
    }
  }

  # Network profile
  network_profile {
    network_plugin     = var.network_plugin
    network_policy     = var.network_policy
    dns_service_ip     = var.dns_service_ip
    service_cidr       = var.service_cidr
    pod_cidr           = var.network_plugin == "kubenet" ? var.pod_cidr : null
    docker_bridge_cidr = var.docker_bridge_cidr
    outbound_type      = var.outbound_type

    dynamic "load_balancer_profile" {
      for_each = var.load_balancer_sku == "standard" ? [1] : []
      content {
        managed_outbound_ip_count = var.outbound_ip_count
      }
    }
  }

  # OIDC issuer (for Workload Identity Federation)
  oidc_issuer_enabled = var.enable_oidc_issuer

  # Monitoring (Azure Monitor container insights)
  dynamic "oms_agent" {
    for_each = var.enable_container_monitoring ? [1] : []
    content {
      log_analytics_workspace_id = var.log_analytics_workspace_id
    }
  }

  # Key Vault integration (CSI driver)
  key_vault_secrets_provider {
    secret_rotation_enabled = var.enable_key_vault_csi
  }

  # Enable cluster auto-upgrade
  auto_scaler_profile {
    enable_cluster_autoscaler                     = var.enable_cluster_autoscaler
    scale_down_delay_after_add                    = var.scale_down_delay_after_add
    scale_down_unneeded                           = var.scale_down_unneeded
    skip_nodes_with_local_storage                 = var.skip_nodes_with_local_storage
    skip_nodes_with_system_pods                   = var.skip_nodes_with_system_pods
    max_graceful_termination_sec                   = var.max_graceful_termination_sec
  }

  dynamic "maintenance_window" {
    for_each = var.maintenance_window != null ? [1] : []
    content {
      allowed {
        day   = maintenance_window.value.day
        hours = maintenance_window.value.hours
      }
    }
  }

  tags = local.common_tags
}

# ─── Additional Node Pools ────────────────────
resource "azurerm_kubernetes_cluster_node_pool" "this" {
  for_each = var.additional_node_pools

  name                  = each.key
  kubernetes_cluster_id = azurerm_kubernetes_cluster.this.id
  vm_size               = each.value.vm_size
  node_count            = lookup(each.value, "node_count", 2)
  enable_auto_scaling   = lookup(each.value, "enable_auto_scaling", true)
  min_count             = lookup(each.value, "min_count", 1)
  max_count             = lookup(each.value, "max_count", 6)
  vnet_subnet_id        = lookup(each.value, "subnet_id", var.subnet_ids[0])
  os_disk_size_gb       = lookup(each.value, "os_disk_size_gb", 50)
  os_type               = lookup(each.value, "os_type", "Linux")
  priority              = lookup(each.value, "priority", "Regular")
  eviction_policy       = lookup(each.value, "eviction_policy", null)
  spot_max_price        = lookup(each.value, "spot_max_price", -1)
  zones                 = lookup(each.value, "zones", ["1", "2", "3"])
  node_labels           = merge(local.common_tags, {
    nodepool-type = each.key
  })
  node_taints           = lookup(each.value, "node_taints", [])

  upgrade_settings {
    max_surge = lookup(each.value, "max_surge", 1)
  }

  tags = local.common_tags

  depends_on = [azurerm_kubernetes_cluster.this]
}

# ─── kubeconfig retrieval ─────────────────────
data "azurerm_kubernetes_cluster" "auth" {
  name                = azurerm_kubernetes_cluster.this.name
  resource_group_name = azurerm_resource_group.this.name

  depends_on = [azurerm_kubernetes_cluster.this]
}