terraform {
  required_version = ">= 1.4.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.0.0, < 5.0.0"
    }
  }
}

variable "subscription_id" {
  type        = string
  description = "Azure subscription ID."
}

variable "location" {
  type    = string
  default = "Central India"
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}

locals {
  vnet_cidr = "10.20.0.0/16"

  subnet_cidrs = {
    web        = cidrsubnet(local.vnet_cidr, 4, 0)
    app        = cidrsubnet(local.vnet_cidr, 4, 1)
    data       = cidrsubnet(local.vnet_cidr, 4, 2)
    management = cidrsubnet(local.vnet_cidr, 4, 3)
  }

  example_host_ip = cidrhost(local.subnet_cidrs.web, 10)
}

resource "azurerm_resource_group" "network" {
  name     = "tf-functions-network-rg"
  location = var.location

  tags = {
    environment = "training"
    managed_by  = "Terraform"
  }
}

resource "azurerm_virtual_network" "demo" {
  name                = "tf-functions-vnet"
  address_space       = [local.vnet_cidr]
  location            = azurerm_resource_group.network.location
  resource_group_name = azurerm_resource_group.network.name

  tags = {
    purpose    = "CIDR function demonstration"
    managed_by = "Terraform"
  }
}

resource "azurerm_subnet" "demo" {
  for_each = local.subnet_cidrs

  name                 = "${each.key}-snet"
  resource_group_name  = azurerm_resource_group.network.name
  virtual_network_name = azurerm_virtual_network.demo.name
  address_prefixes     = [each.value]
}

output "resource_group_name" {
  value = azurerm_resource_group.network.name
}

output "vnet_address_space" {
  value = azurerm_virtual_network.demo.address_space
}

output "calculated_subnet_cidrs" {
  value = local.subnet_cidrs
}

output "created_subnet_ids" {
  value = { for key, subnet in azurerm_subnet.demo : key => subnet.id }
}

output "example_host_ip" {
  value       = local.example_host_ip
  description = "Host offset 10 within the calculated web subnet."
}
