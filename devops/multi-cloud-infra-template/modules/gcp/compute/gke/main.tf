terraform {
  required_version = ">= 1.8"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }
}

# ──────────────────────────────────────────────
# GCP GKE Module
# GKE Cluster (Standard), Node Pools,
# Workload Identity, VPC-native
# ──────────────────────────────────────────────

locals {
  cluster_name = "${var.environment}-gke"
  common_tags = merge(var.tags, {
    Environment = var.environment
    ManagedBy   = "terraform"
    Module      = "gcp/compute/gke"
  })
}

data "google_project" "current" {}

# ─── GKE Cluster ──────────────────────────────
resource "google_container_cluster" "this" {
  name     = local.cluster_name
  location = var.region

  # Remove default node pool — we define our own
  initial_node_count       = 1
  remove_default_node_pool = true

  network    = var.vpc_id
  subnetwork = var.subnet_ids[0]

  # VPC-native (alias IP) is required for Dataplane v2 / network policies
  networking_mode = "VPC_NATIVE"
  ip_allocation_policy {
    cluster_ipv4_cidr_block  = var.cluster_ipv4_cidr
    services_ipv4_cidr_block = var.services_ipv4_cidr
  }

  # Private cluster
  private_cluster_config {
    enable_private_nodes    = var.enable_private_nodes
    enable_private_endpoint = var.enable_private_endpoint
    master_ipv4_cidr_block  = var.master_ipv4_cidr
  }

  # Master authorized networks
  dynamic "master_authorized_networks_config" {
    for_each = length(var.master_authorized_networks) > 0 ? [1] : []
    content {
      dynamic "cidr_blocks" {
        for_each = var.master_authorized_networks
        content {
          cidr_block   = cidr_blocks.value.cidr_block
          display_name = lookup(cidr_blocks.value, "display_name", null)
        }
      }
    }
  }

  # Release channel
  release_channel {
    channel = var.release_channel
  }

  # Workload Identity
  workload_identity_config {
    workload_pool = "${data.google_project.current.project_id}.svc.id.goog"
  }

  # Control plane logging and monitoring
  logging_service    = var.enable_logging ? "logging.googleapis.com/kubernetes" : "none"
  monitoring_service = var.enable_monitoring ? "monitoring.googleapis.com/kubernetes" : "none"

  # Network policy
  dynamic "network_policy" {
    for_each = var.enable_network_policy ? [1] : []
    content {
      enabled = true
      provider = "CALICO"
    }
  }

  # Maintenance window
  dynamic "maintenance_policy" {
    for_each = var.maintenance_window != null ? [1] : []
    content {
      daily_maintenance_window {
        start_time = var.maintenance_window
      }
    }
  }

  # Addons
  addons_config {
    http_load_balancing {
      disabled = !var.enable_http_lb
    }
    horizontal_pod_autoscaling {
      disabled = !var.enable_hpa
    }
    network_policy_config {
      disabled = !var.enable_network_policy
    }
    gce_persistent_disk_csi_driver_config {
      enabled = var.enable_gce_pd_csi
    }
  }

  min_master_version = var.cluster_version

  resource_labels = local.common_tags

  # Allow deletion even if cluster has resources
  deletion_protection = var.deletion_protection
}

# ─── Node Pools ───────────────────────────────
resource "google_container_node_pool" "this" {
  for_each = var.node_pools

  name     = each.key
  location = var.region
  cluster  = google_container_cluster.this.name

  version = lookup(each.value, "version", var.cluster_version)

  initial_node_count = lookup(each.value, "initial_node_count", 1)

  autoscaling {
    min_node_count = lookup(each.value, "min_node_count", 1)
    max_node_count = lookup(each.value, "max_node_count", 6)
  }

  management {
    auto_repair  = lookup(each.value, "auto_repair", true)
    auto_upgrade = lookup(each.value, "auto_upgrade", true)
  }

  node_config {
    machine_type = lookup(each.value, "machine_type", "e2-medium")
    disk_size_gb = lookup(each.value, "disk_size_gb", 50)
    disk_type    = lookup(each.value, "disk_type", "pd-balanced")
    image_type   = lookup(each.value, "image_type", "COS_CONTAINERD")

    # Preemptible / spot
    preemptible = lookup(each.value, "preemptible", false)
    spot        = lookup(each.value, "spot", false)

    # Workload Identity — bind the KSA to a GSA
    dynamic "workload_meta_config" {
      for_each = var.enable_workload_identity ? [1] : []
      content {
        mode = "GKE_METADATA"
      }
    }

    oauth_scopes = lookup(each.value, "oauth_scopes", [
      "https://www.googleapis.com/auth/cloud-platform"
    ])

    labels = merge(local.common_tags, {
      node_pool = each.key
    })

    tags = lookup(each.value, "tags", ["${var.environment}-gke"])

    # Shielded VMs
    shielded_instance_config {
      enable_secure_boot          = lookup(each.value, "enable_secure_boot", true)
      enable_integrity_monitoring = true
    }
  }

  depends_on = [google_container_cluster.this]
}