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
# GCP Networking Module
# VPC (custom mode), subnets (public/private/database),
# Cloud Router, Cloud NAT, VPC Flow Logs,
# Private Google Access, Firewall Rules
# ──────────────────────────────────────────────

locals {
  # GCP regions don't have AZs like AWS; we use subnets per region
  # For multi-zone within a region, we use the region itself
  network_name = "${var.environment}-vpc"

  public_subnet_name   = "${var.environment}-public-subnet"
  private_subnet_name  = "${var.environment}-private-subnet"
  database_subnet_name = "${var.environment}-database-subnet"

  common_tags = merge(var.tags, {
    Environment = var.environment
    ManagedBy   = "terraform"
    Module      = "gcp/networking"
  })
}

# ─── VPC (Custom Mode) ────────────────────────
resource "google_compute_network" "this" {
  name                    = local.network_name
  auto_create_subnetworks = false
  routing_mode            = "REGIONAL"

  description = "VPC for ${var.environment} environment"
}

# ─── Public Subnet ────────────────────────────
resource "google_compute_subnetwork" "public" {
  name          = local.public_subnet_name
  ip_cidr_range = var.public_subnet_cidr
  region        = var.region
  network       = google_compute_network.this.id

  # Private Google Access allows VMs without external IPs to reach Google APIs
  private_ip_google_access = true

  # VPC Flow Logs (sampling, aggregation interval, metadata)
  log_config {
    aggregation_interval = "INTERVAL_10_MIN"
    flow_sampling        = 0.5
    metadata             = "INCLUDE_ALL_METADATA"
  }

  description = "Public subnet for NAT gateways and load balancers"

  labels = local.common_tags
}

# ─── Private Subnet ───────────────────────────
resource "google_compute_subnetwork" "private" {
  name          = local.private_subnet_name
  ip_cidr_range = var.private_subnet_cidr
  region        = var.region
  network       = google_compute_network.this.id

  private_ip_google_access = true

  log_config {
    aggregation_interval = "INTERVAL_10_MIN"
    flow_sampling        = 0.5
    metadata             = "INCLUDE_ALL_METADATA"
  }

  description = "Private subnet for Compute Engine and GKE nodes"

  labels = local.common_tags
}

# ─── Database Subnet ──────────────────────────
resource "google_compute_subnetwork" "database" {
  name          = local.database_subnet_name
  ip_cidr_range = var.database_subnet_cidr
  region        = var.region
  network       = google_compute_network.this.id

  private_ip_google_access = true

  log_config {
    aggregation_interval = "INTERVAL_10_MIN"
    flow_sampling        = 0.5
    metadata             = "INCLUDE_ALL_METADATA"
  }

  description = "Isolated subnet for Cloud SQL databases"

  labels = local.common_tags
}

# ─── Cloud Router (required for Cloud NAT) ────
resource "google_compute_router" "this" {
  name    = "${var.environment}-cloud-router"
  region  = var.region
  network = google_compute_network.this.id

  description = "Cloud Router for Cloud NAT in ${var.environment}"

  labels = local.common_tags
}

# ─── Cloud NAT ────────────────────────────────
resource "google_compute_router_nat" "this" {
  name                               = "${var.environment}-cloud-nat"
  router                             = google_compute_router.this.name
  region                             = var.region
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "LIST_OF_SUBNETWORKS"

  subnetwork {
    name                    = google_compute_subnetwork.private.id
    source_ip_ranges_to_nat = ["ALL_IP_RANGES"]
  }

  subnetwork {
    name                    = google_compute_subnetwork.database.id
    source_ip_ranges_to_nat = ["ALL_IP_RANGES"]
  }

  # Reserve a minimum number of ports per VM
  min_ports_per_vm = 64

  log_config {
    enable = var.enable_nat_logs
    filter = "ERRORS_ONLY"
  }

  description = "Cloud NAT for private subnets in ${var.environment}"

  depends_on = [google_compute_router.this]
}

# ─── Firewall Rules ───────────────────────────
# Allow SSH from IAP (identity-aware proxy) — secure admin access
resource "google_compute_firewall" "allow_ssh_iap" {
  name    = "${var.environment}-allow-ssh-iap"
  network = google_compute_network.this.name

  description = "Allow SSH from Google IAP (35.235.240.0/20)"

  direction = "INGRESS"
  source_ranges = ["35.235.240.0/20"]
  target_tags   = ["${var.environment}-ssh"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
}

# Allow health check probes
resource "google_compute_firewall" "allow_health_checks" {
  name    = "${var.environment}-allow-health-checks"
  network = google_compute_network.this.name

  description = "Allow GCP health check probes"

  direction    = "INGRESS"
  source_ranges = [
    "35.191.0.0/16",
    "130.211.0.0/22",
    "209.85.152.0/22",
    "209.85.204.0/22"
  ]
  target_tags = ["${var.environment}-http"]

  allow {
    protocol = "tcp"
    ports    = ["80", "443"]
  }
}

# Allow HTTP/HTTPS from internet (for load balancers)
resource "google_compute_firewall" "allow_http_https" {
  name    = "${var.environment}-allow-http-https"
  network = google_compute_network.this.name

  description = "Allow HTTP/HTTPS from internet"

  direction    = "INGRESS"
  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["${var.environment}-http"]

  allow {
    protocol = "tcp"
    ports    = ["80", "443"]
  }
}

# Allow internal traffic within VPC
resource "google_compute_firewall" "allow_internal" {
  name    = "${var.environment}-allow-internal"
  network = google_compute_network.this.name

  description = "Allow all internal traffic within the VPC"

  direction    = "INGRESS"
  source_ranges = [var.vpc_cidr]

  allow {
    protocol = "tcp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "udp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "icmp"
  }
}

# Deny all other ingress (default deny is implicit, but explicit is clearer)
resource "google_compute_firewall" "deny_all_other" {
  name    = "${var.environment}-deny-all-other"
  network = google_compute_network.this.name

  description = "Deny all other ingress traffic"

  direction = "INGRESS"
  priority  = 65535
  source_ranges = ["0.0.0.0/0"]

  deny {
    protocol = "all"
  }
}