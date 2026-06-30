terraform {
  required_version = ">= 1.8"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Environment = var.environment
      ManagedBy   = "terraform"
      Project     = "pipelineforge"
    }
  }
}

# Default backend (override via backend.hcl or init -backend-config)
terraform {
  backend "s3" {
    encrypt = true
  }
}