#######################################
# Resource Group - Subscription 1
#######################################

resource "azurerm_resource_group" "rg1" {
  provider = azurerm.mysub

  name     = "rg-mysub"
  location = "Central US"
}

#######################################
# VNET - Subscription 1
#######################################

resource "azurerm_virtual_network" "vnet1" {
  provider = azurerm.mysub

  name                = "vnet-mysub"
  location            = azurerm_resource_group.rg1.location
  resource_group_name = azurerm_resource_group.rg1.name
  address_space       = ["10.10.0.0/16"]
}

#######################################
# Resource Group - Subscription 2
#######################################

resource "azurerm_resource_group" "rg2" {
  provider = azurerm.mysecondsub

  name     = "rg-mysecondsub"
  location = "East US"
}

#######################################
# VNET - Subscription 2
#######################################

resource "azurerm_virtual_network" "vnet2" {
  provider = azurerm.mysecondsub

  name                = "vnet-mysecondsub"
  location            = azurerm_resource_group.rg2.location
  resource_group_name = azurerm_resource_group.rg2.name
  address_space       = ["10.20.0.0/16"]
}
