output "resource_group_name" {
  value = azurerm_resource_group.demo.name
}

output "vnet_name" {
  value = azurerm_virtual_network.demo.name
}

output "vnet_cidr" {
  value = var.vnet_cidr
}

output "calculated_subnet_cidrs" {
  value = local.subnet_cidrs
}

output "subnet_ids" {
  value = { for key, subnet in azurerm_subnet.demo : key => subnet.id }
}

output "common_tags" {
  value = local.all_tags
}

output "subscription_id" {
  value = data.azurerm_client_config.current.subscription_id
}
