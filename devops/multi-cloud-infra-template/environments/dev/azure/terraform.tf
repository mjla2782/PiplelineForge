terraform {
  required_version = ">= 1.8"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
}

provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }

  # Use OIDC-based auth (configured via ARM_OIDC_TOKEN env in CI)
  use_oidc = true

  # Optionally pin subscription in CI via ARM_SUBSCRIPTION_ID
}

# State stored in Azure Storage Account (configured via -backend-config or backend.hcl)
terraform {
  backend "azurerm" {}
}