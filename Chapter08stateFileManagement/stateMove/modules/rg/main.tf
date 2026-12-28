# This is the destination resource address after the move:
# module.resource_group.azurerm_resource_group.rg

resource "azurerm_resource_group" "rg" {
  name     = "RG-StateMove-Demo3"
  location = "Central India"
}
