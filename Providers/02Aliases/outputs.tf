output "subscription_1_resources" {
  description = "Resources created through the mysub provider alias."
  value = {
    resource_group = azurerm_resource_group.rg1.name
    virtual_network = azurerm_virtual_network.vnet1.name
    location = azurerm_resource_group.rg1.location
    vnet_address_space = azurerm_virtual_network.vnet1.address_space
  }
}

output "subscription_2_resources" {
  description = "Resources created through the mysecondsub provider alias."
  value = {
    resource_group = azurerm_resource_group.rg2.name
    virtual_network = azurerm_virtual_network.vnet2.name
    location = azurerm_resource_group.rg2.location
    vnet_address_space = azurerm_virtual_network.vnet2.address_space
  }
}
