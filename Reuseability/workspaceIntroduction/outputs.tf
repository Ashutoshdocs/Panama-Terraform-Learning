output "active_workspace" {
  value       = terraform.workspace
  description = "The currently selected Terraform workspace."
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

output "app_service_plan_sku" {
  value = azurerm_service_plan.app.sku_name
}

output "storage_account_name" {
  value = azurerm_storage_account.app.name
}

output "storage_container_name" {
  value = azurerm_storage_container.appdata.name
}

output "managed_identity_principal_id" {
  value = azurerm_linux_web_app.app.identity[0].principal_id
}

output "workspace_tags" {
  value = local.common_tags
}
