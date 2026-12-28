resource "azurerm_network_interface_backend_address_pool_association" "this" {
  for_each                = var.vm_nic_ids
  network_interface_id    = each.value
  ip_configuration_name   = "internal"
  backend_address_pool_id = var.backend_address_pool_id
}

resource "azurerm_lb_probe" "http" {
  name                = "${var.name_prefix}-http-probe"
  loadbalancer_id     = var.load_balancer_id
  protocol            = "Http"
  port                = var.backend_port
  request_path        = "/"
  interval_in_seconds = 5
  number_of_probes    = 2
}

resource "azurerm_lb_rule" "http" {
  name                           = "${var.name_prefix}-http-rule"
  loadbalancer_id                = var.load_balancer_id
  protocol                       = "Tcp"
  frontend_port                  = var.frontend_port
  backend_port                   = var.backend_port
  frontend_ip_configuration_name = var.frontend_ip_configuration_name
  backend_address_pool_ids       = [var.backend_address_pool_id]
  probe_id                       = azurerm_lb_probe.http.id
  enable_floating_ip             = false
  idle_timeout_in_minutes        = 4
  load_distribution              = "Default"
  disable_outbound_snat          = true
  depends_on = [azurerm_network_interface_backend_address_pool_association.this]
}
