output "resource_group_name" {
  description = "Name of the Resource Group."
  value       = azurerm_resource_group.rg.name
}

output "nsg_name" {
  description = "Name of the Network Security Group."
  value       = azurerm_network_security_group.nsg.name
}

output "nsg_id" {
  description = "Resource ID of the Network Security Group."
  value       = azurerm_network_security_group.nsg.id
}
