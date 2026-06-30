# ──────────────────────────────────────────────
# GCP Compute Engine Module — Outputs
# Common interface matching AWS compute module
# ──────────────────────────────────────────────

output "instance_group_manager_id" {
  description = "The ID of the region instance group manager"
  value       = google_compute_region_instance_group_manager.this.id
}

output "instance_group_manager_name" {
  description = "The name of the region instance group manager"
  value       = google_compute_region_instance_group_manager.this.name
}

output "instance_group_self_link" {
  description = "The self-link of the managed instance group"
  value       = google_compute_region_instance_group_manager.this.instance_group
}

output "instance_template_id" {
  description = "The ID of the instance template"
  value       = google_compute_instance_template.this.id
}

output "instance_template_name" {
  description = "The name of the instance template"
  value       = google_compute_instance_template.this.name
}

output "instance_template_self_link" {
  description = "The self-link of the instance template"
  value       = google_compute_instance_template.this.self_link
}

output "health_check_id" {
  description = "The ID of the health check"
  value       = google_compute_health_check.this.id
}

output "health_check_self_link" {
  description = "The self-link of the health check"
  value       = google_compute_health_check.this.self_link
}

output "autoscaler_name" {
  description = "The name of the autoscaler"
  value       = google_compute_region_autoscaler.this.name
}

output "autoscaler_min_replicas" {
  description = "Minimum number of replicas"
  value       = var.autoscaler_min_replicas
}

output "autoscaler_max_replicas" {
  description = "Maximum number of replicas"
  value       = var.autoscaler_max_replicas
}