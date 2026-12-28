output "vm_nic_ids" {
  description = "Map of VM NIC IDs keyed by vm1 and vm2."
  value       = { for k, v in azurerm_network_interface.this : k => v.id }
}
output "vm_private_ips" {
  value = { for k, v in azurerm_network_interface.this : k => v.private_ip_address }
}
output "vm_public_ips" {
  value = { for k, v in azurerm_public_ip.this : k => v.ip_address }
}
output "vm_urls" {
  value = { for k, v in azurerm_public_ip.this : k => "http://${v.ip_address}:30080" }
}
output "vnet_id" { value = azurerm_virtual_network.this.id }
output "subnet_id" { value = azurerm_subnet.this.id }
output "resource_group_name" { value = var.resource_group_name }
