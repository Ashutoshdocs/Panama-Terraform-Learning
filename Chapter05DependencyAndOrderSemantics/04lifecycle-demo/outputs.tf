output "storage_account_name" {
  value = azurerm_storage_account.demo.name
}

output "primary_blob_endpoint" {
  value = azurerm_storage_account.demo.primary_blob_endpoint
}