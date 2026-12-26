output "environment" {
  value = var.environment
}

output "resource_group_name" {
  value = azurerm_resource_group.app.name
}

output "web_app_name" {
  value = azurerm_linux_web_app.app.name
}

output "web_app_url" {
  value = "https://${azurerm_linux_web_app.app.default_hostname}"
}

output "storage_account_name" {
  value = azurerm_storage_account.appdata.name
}

output "storage_container_name" {
  value = azurerm_storage_container.appdata.name
}
