output "name" {
  description = "Name of the Resource Group managed by this module."
  value       = azurerm_resource_group.rg.name
}

output "id" {
  description = "Azure Resource Manager ID of the Resource Group."
  value       = azurerm_resource_group.rg.id
}

output "location" {
  description = "Azure region of the Resource Group."
  value       = azurerm_resource_group.rg.location
}
