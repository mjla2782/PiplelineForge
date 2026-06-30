# ──────────────────────────────────────────────
# GCP Networking Module — Outputs
# Common interface matching AWS networking module
# ──────────────────────────────────────────────

output "vpc_id" {
  description = "The ID of the VPC (self-link)"
  value       = google_compute_network.this.id
}

output "vpc_name" {
  description = "The name of the VPC"
  value       = google_compute_network.this.name
}

output "public_subnet_ids" {
  description = "List of public subnet IDs (self-links)"
  value       = [google_compute_subnetwork.public.id]
}

output "private_subnet_ids" {
  description = "List of private subnet IDs (self-links)"
  value       = [google_compute_subnetwork.private.id]
}

output "database_subnet_ids" {
  description = "List of database subnet IDs (self-links)"
  value       = [google_compute_subnetwork.database.id]
}

output "public_subnet_cidrs" {
  description = "List of public subnet CIDR blocks"
  value       = [google_compute_subnetwork.public.ip_cidr_range]
}

output "private_subnet_cidrs" {
  description = "List of private subnet CIDR blocks"
  value       = [google_compute_subnetwork.private.ip_cidr_range]
}

output "nat_gateway_ips" {
  description = "List of Cloud NAT public IPs (auto-allocated)"
  value       = []  # GCP Cloud NAT with AUTO_ONLY doesn't expose IPs directly in Terraform
}

output "availability_zones" {
  description = "List of zones in the region"
  value       = ["${var.region}-a", "${var.region}-b", "${var.region}-c"]
}

output "cloud_router_name" {
  description = "The name of the Cloud Router"
  value       = google_compute_router.this.name
}

output "cloud_nat_name" {
  description = "The name of the Cloud NAT"
  value       = google_compute_router_nat.this.name
}