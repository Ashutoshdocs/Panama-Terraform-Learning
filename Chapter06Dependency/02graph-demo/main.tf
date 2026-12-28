##################################################
# TERRAFORM GRAPH + ORDER DEMO
#
# The resources below are written in the WRONG order on purpose:
#   1. Subnet          (needs the VNet and Resource Group)
#   2. Resource Group  (needs nothing)
#   3. VNet            (needs the Resource Group)
#
# Terraform does NOT care about the order of blocks or files.
# It reads the references (resource.name.attribute), builds a
# dependency graph, and creates resources in graph order:
#
#   Resource Group  ->  VNet  ->  Subnet
#
# Destroy runs in the reverse order:
#
#   Subnet  ->  VNet  ->  Resource Group
##################################################

terraform {
  required_version = ">= 1.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "4.78.0"
    }
  }
}

provider "azurerm" {
  features {}

  # azurerm v4.x needs a subscription ID.
  # Uncomment the line below, or export ARM_SUBSCRIPTION_ID.
  # subscription_id = "<your-subscription-id>"
}

##################################################
# SUBNET (WRITTEN FIRST, CREATED LAST)
#
# Two references = two edges in the graph:
#   -> azurerm_resource_group.rg
#   -> azurerm_virtual_network.vnet
##################################################

resource "azurerm_subnet" "app_subnet" {
  name                 = "app-subnet"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name

  address_prefixes = ["10.0.1.0/24"]
}

##################################################
# RESOURCE GROUP (WRITTEN SECOND, CREATED FIRST)
#
# No references to other resources = no incoming
# dependencies. This is a root of the graph.
##################################################

resource "azurerm_resource_group" "rg" {
  name     = "graph-demo-rg"
  location = "Central India"
}

##################################################
# VNET (WRITTEN LAST, CREATED SECOND)
#
# One reference = one edge in the graph:
#   -> azurerm_resource_group.rg
##################################################

resource "azurerm_virtual_network" "vnet" {
  name                = "demo-vnet"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  address_space = ["10.0.0.0/16"]
}
