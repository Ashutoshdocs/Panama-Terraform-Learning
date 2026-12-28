terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

# Service principal login. All four values come from variables,
# which we pass as TF_VAR_ environment variables (never written in a file).
provider "azurerm" {
  features {}

  subscription_id = var.subscription_id # required in azurerm 4.x
  tenant_id       = var.tenant_id
  client_id       = var.client_id
  client_secret   = var.client_secret
}
