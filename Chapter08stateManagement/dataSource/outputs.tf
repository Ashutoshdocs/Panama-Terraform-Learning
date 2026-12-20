output "resource_group_name" {
  description = "Name of the existing Resource Group discovered by the data source."
  value       = data.azurerm_resource_group.existing_rg.name
}

output "resource_group_location" {
  description = "Location of the existing Resource Group discovered by the data source."
  value       = data.azurerm_resource_group.existing_rg.location
}

output "storage_account_name" {
  description = "Name of the newly created Storage Account."
  value       = azurerm_storage_account.storage.name
}

output "storage_account_id" {
  description = "Resource ID of the newly created Storage Account."
  value       = azurerm_storage_account.storage.id
}

output "primary_blob_endpoint" {
  description = "Primary Blob service endpoint."
  value       = azurerm_storage_account.storage.primary_blob_endpoint
}
