output "subscription_id" {
  value = data.azurerm_client_config.current.subscription_id
}

output "tenant_id" {
  value = data.azurerm_client_config.current.tenant_id
}

output "signed_in_object_id" {
  value = data.azurerm_client_config.current.object_id
}

output "subscription_display_name" {
  value = data.azurerm_subscription.current.display_name
}

output "existing_resource_group_name" {
  value = data.azurerm_resource_group.existing.name
}

output "existing_resource_group_location" {
  value = data.azurerm_resource_group.existing.location
}

output "dynamic_lookup_summary" {
  value = local.lookup_summary
}
