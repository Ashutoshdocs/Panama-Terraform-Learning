resource "azurerm_resource_group" "this" {
  name     = "${var.name_prefix}-lb-rg"
  location = var.location
}
module "lb" {
  source              = "../../modules/lb"
  name_prefix         = var.name_prefix
  location            = var.location
  resource_group_name = azurerm_resource_group.this.name
}
