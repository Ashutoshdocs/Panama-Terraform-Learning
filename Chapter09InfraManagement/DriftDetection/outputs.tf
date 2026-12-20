output "resource_group_id" {
  value       = azurerm_resource_group.demo.id
  description = "ID of the resource group managed by this practical."
}

output "resource_group_tags" {
  value       = azurerm_resource_group.demo.tags
  description = "Tags declared in Terraform configuration."
}
