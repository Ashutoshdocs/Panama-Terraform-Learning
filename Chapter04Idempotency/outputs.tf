output "resource_group_name" {
  description = "Name of the created Resource Group."
  value       = azurerm_resource_group.demo.name
}

output "resource_group_location" {
  description = "Azure region of the Resource Group."
  value       = azurerm_resource_group.demo.location
}

output "resource_group_id" {
  description = "Azure Resource Manager ID of the Resource Group."
  value       = azurerm_resource_group.demo.id
}
