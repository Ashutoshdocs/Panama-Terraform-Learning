output "resource_group_name" {
  description = "Imported Resource Group name."
  value       = azurerm_resource_group.rg.name
}

output "resource_group_location" {
  description = "Imported Resource Group location."
  value       = azurerm_resource_group.rg.location
}

output "resource_group_id" {
  description = "Azure Resource Manager ID of the imported Resource Group."
  value       = azurerm_resource_group.rg.id
}

output "vnet_name" {
  description = "Imported Virtual Network name."
  value       = azurerm_virtual_network.vnet.name
}

output "vnet_address_space" {
  description = "Imported Virtual Network address space."
  value       = azurerm_virtual_network.vnet.address_space
}

output "vnet_id" {
  description = "Azure Resource Manager ID of the imported Virtual Network."
  value       = azurerm_virtual_network.vnet.id
}
