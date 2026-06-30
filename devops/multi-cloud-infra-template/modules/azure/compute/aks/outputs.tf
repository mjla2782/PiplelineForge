output "cluster_id" {
  description = "The ID of the AKS cluster"
  value       = azurerm_kubernetes_cluster.this.id
}

output "cluster_name" {
  description = "The name of the AKS cluster"
  value       = azurerm_kubernetes_cluster.this.name
}

output "cluster_endpoint" {
  description = "The API server endpoint URL"
  value       = azurerm_kubernetes_cluster.this.kube_config[0].host
}

output "cluster_fqdn" {
  description = "The FQDN of the cluster"
  value       = azurerm_kubernetes_cluster.this.fqdn
}

output "cluster_version" {
  description = "The Kubernetes version of the cluster"
  value       = azurerm_kubernetes_cluster.this.kubernetes_version
}

output "kubeconfig" {
  description = "Raw kubeconfig for accessing the cluster"
  value       = azurerm_kubernetes_cluster.this.kube_config_raw
  sensitive   = true
}

output "kube_config" {
  description = "Kube config block with host, client_key, client_certificate, cluster_ca_certificate"
  value = {
    host                   = azurerm_kubernetes_cluster.this.kube_config[0].host
    client_key             = azurerm_kubernetes_cluster.this.kube_config[0].client_key
    client_certificate     = azurerm_kubernetes_cluster.this.kube_config[0].client_certificate
    cluster_ca_certificate = azurerm_kubernetes_cluster.this.kube_config[0].cluster_ca_certificate
  }
  sensitive = true
}

output "resource_group_name" {
  description = "The name of the resource group containing the cluster"
  value       = azurerm_resource_group.this.name
}

output "node_resource_group" {
  description = "The auto-generated resource group for node resources"
  value       = azurerm_kubernetes_cluster.this.node_resource_group
}

output "identity_principal_id" {
  description = "The principal ID of the cluster's managed identity"
  value       = azurerm_kubernetes_cluster.this.identity[0].principal_id
}

output "oidc_issuer_url" {
  description = "The OIDC issuer URL for Workload Identity Federation"
  value       = azurerm_kubernetes_cluster.this.oidc_issuer_url
}

output "node_pool_names" {
  description = "Names of all node pools including system pool"
  value = merge(
    { system = azurerm_kubernetes_cluster.this.default_node_pool[0].name },
    { for k, v in azurerm_kubernetes_cluster_node_pool.this : k => v.name }
  )
}

output "system_node_pool_name" {
  description = "The name of the system node pool"
  value       = azurerm_kubernetes_cluster.this.default_node_pool[0].name
}

output "network_profile" {
  description = "The network profile of the cluster"
  value = {
    network_plugin = azurerm_kubernetes_cluster.this.network_profile[0].network_plugin
    network_policy = azurerm_kubernetes_cluster.this.network_profile[0].network_policy
    service_cidr   = azurerm_kubernetes_cluster.this.network_profile[0].service_cidr
  }
}