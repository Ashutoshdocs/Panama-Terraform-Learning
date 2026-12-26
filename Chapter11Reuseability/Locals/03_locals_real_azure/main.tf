terraform {
  required_version = ">= 1.4.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.0.0, < 5.0.0"
    }
  }
}

# AzureRM v4: obtain subscription context from the active Azure CLI login.
data "azurerm_client_config" "current" {}

provider "azurerm" {
  features {}
  subscription_id = data.azurerm_client_config.current.subscription_id
}

# LAB 3:
# Input variables define deployment choices.
# Locals derive standardized names, subnet ranges, and shared tags.
locals {
  environment = lower(var.environment)
  app_name    = lower(var.application)
  region_code = lower(replace(var.location_code, " ", ""))

  # These naming expressions are written once and reused below.
  resource_group_name = "rg-${local.app_name}-${local.environment}-${local.region_code}"
  vnet_name           = "vnet-${local.app_name}-${local.environment}-${local.region_code}"

  # Calculate subnet ranges from the input VNet CIDR.
  subnet_cidrs = {
    web  = cidrsubnet(var.vnet_cidr, var.subnet_newbits, 0)
    app  = cidrsubnet(var.vnet_cidr, var.subnet_newbits, 1)
    data = cidrsubnet(var.vnet_cidr, var.subnet_newbits, 2)
  }

  # Common tags are defined once and reused by multiple Azure resources.
  common_tags = {
    Environment   = local.environment
    Application   = var.application
    Owner         = var.owner
    ManagedBy     = "Terraform"
    Subscription  = data.azurerm_client_config.current.subscription_id
  }

  # Add an environment classification without repeating the common tags.
  environment_tags = {
    EnvironmentClass = local.environment == "prod" ? "production" : "non-production"
  }

  all_tags = merge(local.common_tags, local.environment_tags)
}

resource "azurerm_resource_group" "demo" {
  name     = local.resource_group_name
  location = var.location
  tags     = local.all_tags
}

resource "azurerm_virtual_network" "demo" {
  name                = local.vnet_name
  address_space       = [var.vnet_cidr]
  location            = azurerm_resource_group.demo.location
  resource_group_name = azurerm_resource_group.demo.name
  tags                = local.all_tags
}

resource "azurerm_subnet" "demo" {
  # The local map provides each subnet key and its calculated CIDR.
  for_each = local.subnet_cidrs

  name                 = "snet-${each.key}-${local.environment}"
  resource_group_name  = azurerm_resource_group.demo.name
  virtual_network_name = azurerm_virtual_network.demo.name
  address_prefixes     = [each.value]
}
