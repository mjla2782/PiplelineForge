variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
}

variable "region" {
  description = "GCP region"
  type        = string
  default     = "us-central1"
}

variable "vpc_id" {
  description = "VPC self-link for the cluster"
  type        = string
}

variable "subnet_ids" {
  description = "List of subnet self-links for the cluster"
  type        = list(string)
  min_items   = 1
}

variable "cluster_version" {
  description = "Kubernetes version for the cluster"
  type        = string
  default     = "1.30"
}

variable "cluster_ipv4_cidr" {
  description = "CIDR for pods (VPC-native)"
  type        = string
  default     = "10.4.0.0/14"
}

variable "services_ipv4_cidr" {
  description = "CIDR for services (VPC-native)"
  type        = string
  default     = "10.8.0.0/20"
}

variable "enable_private_nodes" {
  description = "Enable private nodes (no external IPs)"
  type        = bool
  default     = true
}

variable "enable_private_endpoint" {
  description = "Enable private endpoint (master is not publicly accessible)"
  type        = bool
  default     = false
}

variable "master_ipv4_cidr" {
  description = "CIDR for the master control plane (must be /28)"
  type        = string
  default     = "172.16.0.0/28"
}

variable "master_authorized_networks" {
  description = "List of authorized networks for master access"
  type = list(object({
    cidr_block   = string
    display_name = optional(string)
  }))
  default = []
}

variable "release_channel" {
  description = "GKE release channel (UNSPECIFIED, RAPID, REGULAR, STABLE)"
  type        = string
  default     = "REGULAR"
}

variable "enable_logging" {
  description = "Enable Cloud Logging for the cluster"
  type        = bool
  default     = true
}

variable "enable_monitoring" {
  description = "Enable Cloud Monitoring for the cluster"
  type        = bool
  default     = true
}

variable "enable_network_policy" {
  description = "Enable network policy (Calico)"
  type        = bool
  default     = false
}

variable "enable_http_lb" {
  description = "Enable HTTP load balancing add-on"
  type        = bool
  default     = true
}

variable "enable_hpa" {
  description = "Enable horizontal pod autoscaling add-on"
  type        = bool
  default     = true
}

variable "enable_gce_pd_csi" {
  description = "Enable GCE Persistent Disk CSI driver"
  type        = bool
  default     = true
}

variable "enable_workload_identity" {
  description = "Enable Workload Identity for GKE"
  type        = bool
  default     = true
}

variable "maintenance_window" {
  description = "Daily maintenance window start time (e.g., '03:00')"
  type        = string
  default     = "03:00"
}

variable "deletion_protection" {
  description = "Enable deletion protection on the cluster"
  type        = bool
  default     = false
}

variable "node_pools" {
  description = "Map of node pool configurations"
  type = map(object({
    machine_type      = optional(string, "e2-medium")
    disk_size_gb      = optional(number, 50)
    disk_type         = optional(string, "pd-balanced")
    image_type        = optional(string, "COS_CONTAINERD")
    initial_node_count = optional(number, 1)
    min_node_count    = optional(number, 1)
    max_node_count    = optional(number, 6)
    preemptible       = optional(bool, false)
    spot              = optional(bool, false)
    auto_repair       = optional(bool, true)
    auto_upgrade      = optional(bool, true)
    version           = optional(string)
    oauth_scopes      = optional(list(string))
    tags              = optional(list(string))
    enable_secure_boot = optional(bool, true)
  }))
  default = {
    main = {
      machine_type      = "e2-medium"
      initial_node_count = 2
      min_node_count    = 2
      max_node_count    = 6
    }
  }
}

variable "tags" {
  description = "Additional labels to apply to all resources"
  type        = map(string)
  default     = {}
}