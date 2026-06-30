variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID for the cluster"
  type        = string
}

variable "subnet_ids" {
  description = "List of subnet IDs for the EKS control plane (public or private)"
  type        = list(string)
}

variable "node_subnet_ids" {
  description = "List of subnet IDs for node groups (usually private)"
  type        = list(string)
}

variable "cluster_version" {
  description = "Kubernetes version for the cluster"
  type        = string
  default     = "1.30"
}

variable "endpoint_private_access" {
  description = "Enable private API server endpoint"
  type        = bool
  default     = true
}

variable "endpoint_public_access" {
  description = "Enable public API server endpoint"
  type        = bool
  default     = false
}

variable "public_access_cidrs" {
  description = "CIDR blocks for public API server endpoint"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "security_group_ids" {
  description = "Additional security group IDs for the EKS cluster"
  type        = list(string)
  default     = []
}

variable "create_cluster_security_group" {
  description = "Create a dedicated security group for the cluster"
  type        = bool
  default     = true
}

variable "cluster_api_cidrs" {
  description = "CIDRs allowed to access the cluster API"
  type        = list(string)
  default     = ["10.0.0.0/8"]
}

variable "cluster_log_types" {
  description = "List of EKS control plane log types to enable"
  type        = list(string)
  default     = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
}

variable "enable_irsa" {
  description = "Enable IAM Roles for Service Accounts (IRSA)"
  type        = bool
  default     = true
}

variable "irsa_roles" {
  description = "Map of IRSA role configurations"
  type = map(object({
    namespace       = string
    service_account = string
    policy_arns     = list(string)
  }))
  default = {}
}

variable "managed_node_groups" {
  description = "Map of managed node group configurations"
  type = map(object({
    instance_types  = list(string)
    desired_size    = optional(number, 2)
    max_size        = optional(number, 6)
    min_size        = optional(number, 1)
    disk_size       = optional(number, 50)
    capacity_type   = optional(string, "ON_DEMAND")
    max_unavailable = optional(number)
    labels          = optional(map(string), {})
    release_version = optional(string)
  }))
  default = {
    main = {
      instance_types = ["t3.medium"]
      desired_size   = 2
      max_size       = 6
      min_size       = 1
      disk_size      = 50
    }
  }
}

variable "enable_vpc_cni" {
  description = "Install VPC CNI add-on"
  type        = bool
  default     = true
}

variable "vpc_cni_version" {
  description = "Version of the VPC CNI add-on"
  type        = string
  default     = null
}

variable "enable_coredns" {
  description = "Install CoreDNS add-on"
  type        = bool
  default     = true
}

variable "coredns_version" {
  description = "Version of the CoreDNS add-on"
  type        = string
  default     = null
}

variable "enable_kube_proxy" {
  description = "Install kube-proxy add-on"
  type        = bool
  default     = true
}

variable "kube_proxy_version" {
  description = "Version of the kube-proxy add-on"
  type        = string
  default     = null
}

variable "tags" {
  description = "Additional tags to apply to all resources"
  type        = map(string)
  default     = {}
}