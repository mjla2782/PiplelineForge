# ──────────────────────────────────────────────
# Azure Networking Module — Outputs
# Standard interface matching AWS/GCP networking modules
# ──────────────────────────────────────────────

output "resource_group_name" {
  description = "The name of the resource group"
  value       = azurerm_resource_group.this.name
}

output "vnet_id" {
  description = "The ID of the Virtual Network"
  value       = azurerm_virtual_network.this.id
}

output "vnet_name" {
  description = "The name of the Virtual Network"
  value       = azurerm_virtual_network.this.name
}

output "vnet_cidr_block" {
  description = "The CIDR block of the VNet"
  value       = azurerm_virtual_network.this.address_space[0]
}

output "public_subnet_ids" {
  description = "List of public subnet IDs"
  value       = [azurerm_subnet.public.id]
}

output "private_subnet_ids" {
  description = "List of private subnet IDs"
  value       = [azurerm_subnet.private.id]
}

output "database_subnet_ids" {
  description = "List of database subnet IDs"
  value       = [azurerm_subnet.database.id]
}

output "public_subnet_cidrs" {
  description = "List of public subnet CIDR blocks"
  value       = [azurerm_subnet.public.address_prefixes[0]]
}

output "private_subnet_cidrs" {
  description = "List of private subnet CIDR blocks"
  value       = [azurerm_subnet.private.address_prefixes[0]]
}

output "nat_gateway_ips" {
  description = "List of NAT Gateway public IPs"
  value       = [azurerm_public_ip.nat.ip_address]
}

output "availability_zones" {
  description = "List of availability zones in the region (Azure uses fault/update domains)"
  value       = ["1", "2", "3"]
}

output "nat_gateway_id" {
  description = "The ID of the NAT Gateway"
  value       = azurerm_nat_gateway.this.id
}

output "location" {
  description = "The Azure region used"
  value       = azurerm_resource_group.this.location
}