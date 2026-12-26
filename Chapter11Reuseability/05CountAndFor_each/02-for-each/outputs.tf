output "resource_group_names" {
  description = "Map of environment keys to resource group names."
  value       = { for key, rg in azurerm_resource_group.demo : key => rg.name }
}

output "resource_group_ids" {
  value = { for key, rg in azurerm_resource_group.demo : key => rg.id }
}
