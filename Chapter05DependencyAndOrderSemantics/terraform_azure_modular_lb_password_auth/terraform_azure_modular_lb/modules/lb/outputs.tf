output "load_balancer_id" { value = azurerm_lb.this.id }
output "frontend_ip_configuration_id" {
  value = "${azurerm_lb.this.id}/frontendIPConfigurations/public-frontend"
}
output "backend_address_pool_id" { value = azurerm_lb_backend_address_pool.this.id }
output "public_ip_address" { value = azurerm_public_ip.this.ip_address }
output "public_ip_id" { value = azurerm_public_ip.this.id }
