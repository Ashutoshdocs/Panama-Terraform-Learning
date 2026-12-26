terraform {
  required_version = ">= 1.4.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.0.0, < 5.0.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = data.azurerm_client_config.current.subscription_id
}

# Reads the identity and subscription context of the current Azure CLI login.
data "azurerm_client_config" "current" {}

# Reads metadata about the subscription selected by Azure CLI.
data "azurerm_subscription" "current" {}

# Looks up an existing Resource Group. This data source does not create it.
data "azurerm_resource_group" "existing" {
  name = var.existing_resource_group_name
}

locals {
  subscription_short = substr(replace(data.azurerm_client_config.current.subscription_id, "-", ""), 0, 8)

  lookup_summary = "subscription-${local.subscription_short}-${data.azurerm_resource_group.existing.location}"
}
