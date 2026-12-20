# Read an existing Resource Group.
# This data source does NOT create or manage the Resource Group.
data "azurerm_resource_group" "existing_rg" {
  name = var.resource_group_name
}
