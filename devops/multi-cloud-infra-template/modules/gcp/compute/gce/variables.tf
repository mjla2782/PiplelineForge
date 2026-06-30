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
  description = "VPC self-link (from networking module)"
  type        = string
}

variable "subnet_ids" {
  description = "List of subnet self-links for the instance group"
  type        = list(string)
}

variable "machine_type" {
  description = "GCE machine type"
  type        = string
  default     = "e2-medium"
}

variable "source_image" {
  description = "Source image for boot disk"
  type        = string
  default     = "projects/ubuntu-os-cloud/global/images/family/ubuntu-2204-lts"
}

variable "disk_size_gb" {
  description = "Boot disk size in GB"
  type        = number
  default     = 30
}

variable "disk_type" {
  description = "Boot disk type (pd-standard, pd-balanced, pd-ssd)"
  type        = string
  default     = "pd-balanced"
}

variable "metadata" {
  description = "Metadata key-value pairs to attach to instances"
  type        = map(string)
  default     = {}
}

variable "service_account_scopes" {
  description = "List of OAuth scopes for the service account"
  type        = list(string)
  default = [
    "https://www.googleapis.com/auth/cloud-platform"
  ]
}

variable "distribution_policy_zones" {
  description = "List of zones to distribute instances across"
  type        = list(string)
  default     = ["us-central1-a", "us-central1-b"]
}

variable "mig_target_size" {
  description = "Target size of the managed instance group"
  type        = number
  default     = 2
}

variable "max_surge" {
  description = "Maximum number of extra instances during rolling updates"
  type        = number
  default     = 1
}

variable "max_unavailable" {
  description = "Maximum number of instances unavailable during rolling updates"
  type        = number
  default     = 0
}

variable "min_ready_sec" {
  description = "Minimum time to wait before declaring an instance healthy"
  type        = number
  default     = 30
}

variable "auto_healing_initial_delay" {
  description = "Initial delay for auto-healing (seconds)"
  type        = number
  default     = 180
}

# Health check variables
variable "health_check_protocol" {
  description = "Protocol for health checks (HTTP or TCP)"
  type        = string
  default     = "HTTP"
}

variable "health_check_port" {
  description = "Port for health checks"
  type        = number
  default     = 80
}

variable "health_check_path" {
  description = "Request path for HTTP health checks"
  type        = string
  default     = "/health"
}

variable "health_check_interval" {
  description = "Interval between health checks (seconds)"
  type        = number
  default     = 10
}

variable "health_check_timeout" {
  description = "Timeout for each health check (seconds)"
  type        = number
  default     = 5
}

variable "health_check_healthy_threshold" {
  description = "Consecutive successes to mark instance healthy"
  type        = number
  default     = 2
}

variable "health_check_unhealthy_threshold" {
  description = "Consecutive failures to mark instance unhealthy"
  type        = number
  default     = 3
}

# Autoscaler variables
variable "autoscaler_min_replicas" {
  description = "Minimum number of replicas"
  type        = number
  default     = 2
}

variable "autoscaler_max_replicas" {
  description = "Maximum number of replicas"
  type        = number
  default     = 6
}

variable "autoscaler_cooldown_period" {
  description = "Cool-down period after scaling (seconds)"
  type        = number
  default     = 60
}

variable "autoscaler_cpu_target" {
  description = "Target CPU utilization (0.0–1.0)"
  type        = number
  default     = 0.75
}

variable "autoscaler_lb_target" {
  description = "Target load balancing utilization (null to disable)"
  type        = number
  default     = null
}

variable "tags" {
  description = "Additional labels to apply to all resources"
  type        = map(string)
  default     = {}
}