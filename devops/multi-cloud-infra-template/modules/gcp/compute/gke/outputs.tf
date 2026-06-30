output "cluster_id" {
  description = "The fully qualified ID of the GKE cluster"
  value       = google_container_cluster.this.id
}

output "cluster_name" {
  description = "The name of the GKE cluster"
  value       = google_container_cluster.this.name
}

output "cluster_endpoint" {
  description = "The API server endpoint IP/hostname"
  value       = google_container_cluster.this.private_cluster_config[0].private_endpoint != ""
    ? google_container_cluster.this.private_cluster_config[0].private_endpoint
    : google_container_cluster.this.endpoint
}

output "cluster_public_endpoint" {
  description = "The public API server endpoint"
  value       = google_container_cluster.this.endpoint
}

output "cluster_version" {
  description = "The Kubernetes version of the cluster"
  value       = google_container_cluster.this.min_master_version
}

output "cluster_ca_certificate" {
  description = "Base64-encoded CA certificate for the cluster"
  value       = google_container_cluster.this.master_auth[0].cluster_ca_certificate
  sensitive   = true
}

output "kubeconfig" {
  description = "Kubeconfig for accessing the cluster"
  value = templatefile("${path.module}/templates/kubeconfig.tpl", {
    cluster_name    = google_container_cluster.this.name
    cluster_endpoint = google_container_cluster.this.endpoint
    cluster_ca     = google_container_cluster.this.master_auth[0].cluster_ca_certificate
    project_id     = google_container_cluster.this.project
    region         = var.region
  })
  sensitive = true
}

output "workload_identity_pool" {
  description = "Workload Identity pool (project.svc.id.goog)"
  value       = google_container_cluster.this.workload_identity_config[0].workload_pool
}

output "node_pool_names" {
  description = "Names of the node pools"
  value       = { for k, v in google_container_node_pool.this : k => v.name }
}

output "location" {
  description = "The location (region) of the cluster"
  value       = google_container_cluster.this.location
}

output "network" {
  description = "The self-link of the VPC used by the cluster"
  value       = google_container_cluster.this.network
}

output "subnetwork" {
  description = "The self-link of the subnetwork used by the cluster"
  value       = google_container_cluster.this.subnetwork
}