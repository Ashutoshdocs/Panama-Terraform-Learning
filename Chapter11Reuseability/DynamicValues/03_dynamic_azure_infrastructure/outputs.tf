output "resource_group_name" {
  value = azurerm_resource_group.app.name
}

output "resource_group_id" {
  value = azurerm_resource_group.app.id
}

output "virtual_network_name" {
  value = azurerm_virtual_network.app.name
}

output "vnet_address_space" {
  value = azurerm_virtual_network.app.address_space
}

output "subnet_ids" {
  value = { for key, subnet in azurerm_subnet.app : key => subnet.id }
}

output "storage_account_name" {
  value = azurerm_storage_account.app.name
}

output "storage_account_id" {
  value = azurerm_storage_account.app.id
}

output "deployment_tags" {
  value = local.all_tags
}

output "subscription_id_used" {
  value = data.azurerm_client_config.current.subscription_id
}
