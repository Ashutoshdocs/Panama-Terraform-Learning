resource "azurerm_public_ip" "this" {
  name                = "${var.name_prefix}-lb-pip"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_lb" "this" {
  name                = "${var.name_prefix}-lb"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "Standard"

  frontend_ip_configuration {
    name                 = "public-frontend"
    public_ip_address_id = azurerm_public_ip.this.id
  }
}

# Intentionally empty: backend associations and rules are created by lb_config.
resource "azurerm_lb_backend_address_pool" "this" {
  name            = "${var.name_prefix}-backend-pool"
  loadbalancer_id = azurerm_lb.this.id
}
