output "resource_group_name" {
  description = "Resource group created by this lab."
  value       = azurerm_resource_group.lab.name
}

output "storage_account_name" {
  description = "Globally unique storage account created by this lab."
  value       = azurerm_storage_account.lab.name
}

output "storage_account_id" {
  description = "Azure resource ID of the storage account."
  value       = azurerm_storage_account.lab.id
}
