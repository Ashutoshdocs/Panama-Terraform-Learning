output "resource_group_name" {
  value = azurerm_resource_group.demo.name
}

output "location" {
  value = azurerm_resource_group.demo.location
}

output "environment" {
  value = azurerm_resource_group.demo.tags["Environment"]
}

output "owner" {
  value = azurerm_resource_group.demo.tags["Owner"]
}

output "project" {
  value = azurerm_resource_group.demo.tags["Project"]
}