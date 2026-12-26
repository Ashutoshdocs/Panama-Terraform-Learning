output "resource_group_names" {
  description = "Names of the resource groups created by count."
  value       = azurerm_resource_group.demo[*].name
}

output "resource_group_ids" {
  value = azurerm_resource_group.demo[*].id
}
