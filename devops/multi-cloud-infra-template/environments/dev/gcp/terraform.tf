terraform {
  required_version = ">= 1.8"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region

  default_labels = {
    Environment = var.environment
    ManagedBy   = "terraform"
    Project     = "pipelineforge"
  }
}

# State stored in GCS bucket (configure via -backend-config or backend.tf)
terraform {
  backend "gcs" {}
}