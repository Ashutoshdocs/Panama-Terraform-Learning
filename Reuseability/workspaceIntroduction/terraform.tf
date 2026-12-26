terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.0.0, < 5.0.0"
    }
    random = {
      source  = "hashicorp/random"
      version = ">= 3.5.0, < 4.0.0"
    }
  }
}

# Authenticate using Azure CLI:
#   az login
#   az account set --subscription "<SUBSCRIPTION_ID>"
#
# Optionally set ARM_SUBSCRIPTION_ID in the shell environment.
provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}
