terraform {
  required_version = ">= 1.4.0"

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

# Read the current Azure CLI identity and selected subscription.
data "azurerm_client_config" "current" {}

provider "azurerm" {
  features {}
  subscription_id = data.azurerm_client_config.current.subscription_id
}

resource "random_string" "storage_suffix" {
  length  = 5
  lower   = true
  upper   = false
  numeric = true
  special = false
}

locals {
  environment = lower(var.environment)
  app_name    = lower(var.application)
  region_code = lower(replace(var.location_code, " ", ""))

  # Interpolation: combine variables, locals, and Azure data-source values.
  resource_group_name = "rg-${local.app_name}-${local.environment}-${local.region_code}"
  vnet_name           = "vnet-${local.app_name}-${local.environment}-${local.region_code}"
  storage_account_name = "st${substr(
    replace(data.azurerm_client_config.current.subscription_id, "-", ""),
    0,
    8
  )}${random_string.storage_suffix.result}"

  subnet_prefixes = {
    web = cidrsubnet(var.address_space[0], 8, 1)
    app = cidrsubnet(var.address_space[0], 8, 2)
  }

  common_tags = {
    application     = var.application
    environment     = local.environment
    location        = var.location
    owner           = var.owner
    managed_by      = "Terraform"
    subscription_id = data.azurerm_client_config.current.subscription_id
  }

  environment_tags = {
    cost_center = local.environment == "prod" ? "production" : "non-production"
  }

  all_tags = merge(local.common_tags, local.environment_tags)
}

resource "azurerm_resource_group" "app" {
  name     = local.resource_group_name
  location = var.location
  tags     = local.all_tags
}

resource "azurerm_virtual_network" "app" {
  name                = local.vnet_name
  address_space       = var.address_space
  location            = azurerm_resource_group.app.location
  resource_group_name = azurerm_resource_group.app.name
  tags                = local.all_tags
}

resource "azurerm_subnet" "app" {
  for_each = local.subnet_prefixes

  name                 = "snet-${each.key}-${local.environment}"
  resource_group_name  = azurerm_resource_group.app.name
  virtual_network_name = azurerm_virtual_network.app.name
  address_prefixes     = [each.value]
}

resource "azurerm_storage_account" "app" {
  name                     = local.storage_account_name
  resource_group_name      = azurerm_resource_group.app.name
  location                 = azurerm_resource_group.app.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  min_tls_version          = "TLS1_2"
  tags                     = local.all_tags
}
