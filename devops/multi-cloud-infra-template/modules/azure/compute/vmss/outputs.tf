# ──────────────────────────────────────────────
# Azure Compute Module (VMSS) — Outputs
# Standard interface matching AWS/GCP compute modules
# ──────────────────────────────────────────────

output "vmss_id" {
  description = "The ID of the Virtual Machine Scale Set"
  value       = azurerm_linux_virtual_machine_scale_set.this.id
}

output "vmss_name" {
  description = "The name of the Virtual Machine Scale Set"
  value       = azurerm_linux_virtual_machine_scale_set.this.name
}

output "vmss_instance_count" {
  description = "The current instance count of the VMSS"
  value       = azurerm_linux_virtual_machine_scale_set.this.instances
}

output "load_balancer_id" {
  description = "The ID of the load balancer (if created)"
  value       = var.create_health_probe ? azurerm_lb.this[0].id : null
}

output "load_balancer_public_ip" {
  description = "The public IP address of the load balancer (if created)"
  value       = var.create_health_probe ? azurerm_public_ip.lb[0].ip_address : null
}

output "health_probe_id" {
  description = "The ID of the health probe (if created)"
  value       = var.create_health_probe ? azurerm_lb_probe.this[0].id : null
}

output "autoscaler_name" {
  description = "The name of the autoscale setting (if enabled)"
  value       = var.enable_autoscale ? azurerm_monitor_autoscale_setting.this[0].name : null
}

output "autoscaler_min_capacity" {
  description = "Minimum capacity for autoscale"
  value       = var.autoscale_minimum_capacity
}

output "autoscaler_max_capacity" {
  description = "Maximum capacity for autoscale"
  value       = var.autoscale_maximum_capacity
}

output "application_security_group_id" {
  description = "The ID of the application security group"
  value       = azurerm_application_security_group.this.id
}