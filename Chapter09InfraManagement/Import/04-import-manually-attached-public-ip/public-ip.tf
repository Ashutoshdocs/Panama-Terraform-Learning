# This resource block represents the Public IP that was created manually.
# Confirm SKU, allocation method, zones, tags, domain_name_label, etc. match
# the existing Azure Public IP before running terraform plan.
resource "azurerm_public_ip" "vm_pip" {
  name                = var.public_ip_name
  resource_group_name = var.resource_group_name
  location            = var.location
  allocation_method   = "Static"
  sku                 = "Standard"
}
