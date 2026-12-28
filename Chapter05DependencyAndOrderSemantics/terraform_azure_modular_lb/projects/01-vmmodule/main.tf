resource "azurerm_resource_group" "this" {
  name     = "${var.name_prefix}-vm-rg"
  location = var.location
}
module "vm" {
  source               = "../../modules/vm"
  name_prefix          = var.name_prefix
  location             = var.location
  resource_group_name  = azurerm_resource_group.this.name
  admin_username       = var.admin_username
  admin_ssh_public_key = var.admin_ssh_public_key
  vm_size              = var.vm_size
}
