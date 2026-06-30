variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
}

variable "location" {
  description = "Azure region (location)"
  type        = string
  default     = "EastUS"
}

variable "subnet_ids" {
  description = "List of subnet IDs for the cluster"
  type        = list(string)
  min_items   = 1
}

variable "kubernetes_version" {
  description = "Kubernetes version for the cluster"
  type        = string
  default     = "1.30"
}

variable "system_node_pool" {
  description = "Configuration for the system node pool"
  type = object({
    vm_size             = optional(string, "Standard_D2s_v3")
    node_count          = optional(number, 2)
    enable_auto_scaling = optional(bool, true)
    min_count           = optional(number, 2)
    max_count           = optional(number, 5)
    os_disk_size_gb     = optional(number, 50)
    max_surge           = optional(number, 1)
    zones               = optional(list(string), ["1", "2"])
  })
  default = {}
}

variable "additional_node_pools" {
  description = "Map of additional node pool configurations"
  type = map(object({
    vm_size             = string
    node_count          = optional(number, 2)
    enable_auto_scaling = optional(bool, true)
    min_count           = optional(number, 1)
    max_count           = optional(number, 6)
    os_disk_size_gb     = optional(number, 50)
    os_type             = optional(string, "Linux")
    priority            = optional(string, "Regular")
    eviction_policy     = optional(string)
    spot_max_price      = optional(number, -1)
    max_surge           = optional(number, 1)
    subnet_id           = optional(string)
    zones               = optional(list(string), ["1", "2", "3"])
    node_taints         = optional(list(string), [])
  }))
  default = {}
}

# ─── Identity ─────────────────────────────────
variable "use_managed_identity" {
  description = "Use managed identity instead of service principal"
  type        = bool
  default     = true
}

# ─── RBAC / Azure AD ──────────────────────────
variable "enable_rbac" {
  description = "Enable Kubernetes RBAC"
  type        = bool
  default     = true
}

variable "enable_azure_ad" {
  description = "Enable Azure AD integration for RBAC"
  type        = bool
  default     = true
}

variable "azure_rbac_enabled" {
  description = "Enable Azure RBAC for Kubernetes authorization"
  type        = bool
  default     = true
}

variable "azure_ad_tenant_id" {
  description = "Azure AD tenant ID for cluster auth"
  type        = string
  default     = null
}

variable "azure_ad_admin_group_ids" {
  description = "List of AAD group IDs with admin access"
  type        = list(string)
  default     = []
}

# ─── Network ──────────────────────────────────
variable "network_plugin" {
  description = "Network plugin (azure, kubenet)"
  type        = string
  default     = "azure"
}

variable "network_policy" {
  description = "Network policy (calico, azure)"
  type        = string
  default     = "calico"
}

variable "dns_service_ip" {
  description = "DNS service IP"
  type        = string
  default     = "10.0.0.10"
}

variable "service_cidr" {
  description = "CIDR for Kubernetes services"
  type        = string
  default     = "10.0.0.0/16"
}

variable "pod_cidr" {
  description = "CIDR for pods (kubenet only)"
  type        = string
  default     = null
}

variable "docker_bridge_cidr" {
  description = "Docker bridge CIDR"
  type        = string
  default     = "172.17.0.1/16"
}

variable "outbound_type" {
  description = "Outbound type (loadBalancer, userDefinedRouting, managedNATGateway)"
  type        = string
  default     = "loadBalancer"
}

variable "load_balancer_sku" {
  description = "Load balancer SKU (basic, standard)"
  type        = string
  default     = "standard"
}

variable "outbound_ip_count" {
  description = "Number of managed outbound IPs"
  type        = number
  default     = 1
}

# ─── Autoscaling ──────────────────────────────
variable "enable_cluster_autoscaler" {
  description = "Enable cluster autoscaler"
  type        = bool
  default     = true
}

variable "scale_down_delay_after_add" {
  description = "Delay after adding a node before scale-down"
  type        = string
  default     = "10m"
}

variable "scale_down_unneeded" {
  description = "How long an unneeded node should be kept"
  type        = string
  default     = "10m"
}

variable "skip_nodes_with_local_storage" {
  description = "Skip nodes with local storage during scale-down"
  type        = bool
  default     = false
}

variable "skip_nodes_with_system_pods" {
  description = "Skip nodes with system pods during scale-down"
  type        = bool
  default     = false
}

variable "max_graceful_termination_sec" {
  description = "Maximum graceful termination seconds"
  type        = number
  default     = 600
}

# ─── Add-ons ──────────────────────────────────
variable "enable_oidc_issuer" {
  description = "Enable OIDC issuer for Workload Identity Federation"
  type        = bool
  default     = true
}

variable "enable_container_monitoring" {
  description = "Enable Azure Monitor container insights"
  type        = bool
  default     = false
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace ID for container monitoring"
  type        = string
  default     = null
}

variable "enable_key_vault_csi" {
  description = "Enable Key Vault CSI driver (secrets store)"
  type        = bool
  default     = true
}

variable "maintenance_window" {
  description = "Maintenance window configuration"
  type = object({
    day   = string
    hours = list(number)
  })
  default = null
}

variable "tags" {
  description = "Additional tags to apply to all resources"
  type        = map(string)
  default     = {}
}