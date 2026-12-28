output "probe_id" { value = azurerm_lb_probe.http.id }
output "load_balancing_rule_id" { value = azurerm_lb_rule.http.id }
output "backend_association_ids" {
  value = { for k, v in azurerm_network_interface_backend_address_pool_association.this : k => v.id }
}
