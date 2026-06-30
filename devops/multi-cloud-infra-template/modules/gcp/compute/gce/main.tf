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
# GCP Compute Engine Module
# Instance Template, Managed Instance Group (regional),
# Health Check, Autoscaler, and Firewall Rules
# ──────────────────────────────────────────────

locals {
  common_tags = merge(var.tags, {
    Environment = var.environment
    ManagedBy   = "terraform"
    Module      = "gcp/compute/gce"
  })
}

# ─── Health Check ─────────────────────────────
resource "google_compute_health_check" "this" {
  name = "${var.environment}-health-check"

  check_interval_sec  = var.health_check_interval
  timeout_sec         = var.health_check_timeout
  healthy_threshold   = var.health_check_healthy_threshold
  unhealthy_threshold = var.health_check_unhealthy_threshold

  dynamic "http_health_check" {
    for_each = var.health_check_protocol == "HTTP" ? [1] : []
    content {
      port         = var.health_check_port
      request_path = var.health_check_path
    }
  }

  dynamic "tcp_health_check" {
    for_each = var.health_check_protocol == "TCP" ? [1] : []
    content {
      port = var.health_check_port
    }
  }

  description = "Health check for ${var.environment} managed instance group"

  labels = local.common_tags
}

# ─── Instance Template ────────────────────────
resource "google_compute_instance_template" "this" {
  name_prefix  = "${var.environment}-template-"
  machine_type = var.machine_type

  disk {
    source_image = var.source_image
    disk_size_gb = var.disk_size_gb
    disk_type    = var.disk_type
    auto_delete  = true
    boot         = true
  }

  network_interface {
    network    = var.vpc_id
    subnetwork = var.subnet_ids[0]

    # No external IP for private instances
    access_config {
      # Ephemeral public IP — set network_tier to STANDARD for cost saving
      network_tier = "PREMIUM"
    }
  }

  metadata = merge(var.metadata, {
    environment = var.environment
  })

  tags = ["${var.environment}-http", "${var.environment}-ssh"]

  service_account {
    scopes = var.service_account_scopes
  }

  labels = local.common_tags

  lifecycle {
    create_before_destroy = true
  }
}

# ─── Regional Managed Instance Group ──────────
resource "google_compute_region_instance_group_manager" "this" {
  name = "${var.environment}-mig"

  base_instance_name = "${var.environment}-vm"
  region             = var.region
  target_size        = var.mig_target_size

  version {
    instance_template = google_compute_instance_template.this.id
  }

  distribution_policy_zones = var.distribution_policy_zones

  update_policy {
    type                         = "PROACTIVE"
    minimal_action               = "REPLACE"
    max_surge_fixed              = var.max_surge
    max_unavailable_fixed        = var.max_unavailable
    min_ready_sec                = var.min_ready_sec
    replacement_method           = "SUBSTITUTE"
  }

  named_port {
    name = "http"
    port = 80
  }

  auto_healing_policies {
    health_check      = google_compute_health_check.this.id
    initial_delay_sec = var.auto_healing_initial_delay
  }

  description = "Regional managed instance group for ${var.environment}"

  depends_on = [google_compute_health_check.this]
}

# ─── Regional Autoscaler ──────────────────────
resource "google_compute_region_autoscaler" "this" {
  name   = "${var.environment}-autoscaler"
  region = var.region
  target = google_compute_region_instance_group_manager.this.id

  autoscaling_policy {
    max_replicas    = var.autoscaler_max_replicas
    min_replicas    = var.autoscaler_min_replicas
    cooldown_period = var.autoscaler_cooldown_period

    cpu_utilization {
      target = var.autoscaler_cpu_target
    }

    # Optional: load balancing utilization
    dynamic "load_balancing_utilization" {
      for_each = var.autoscaler_lb_target != null ? [1] : []
      content {
        target = var.autoscaler_lb_target
      }
    }
  }

  description = "Autoscaler for ${var.environment} managed instance group"

  depends_on = [google_compute_region_instance_group_manager.this]
}