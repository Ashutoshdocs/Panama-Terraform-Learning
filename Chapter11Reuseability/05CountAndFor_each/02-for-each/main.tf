resource "azurerm_resource_group" "demo" {
  for_each = var.environments

  name     = "${var.name_prefix}-${each.key}"
  location = each.value.location

  tags = {
    Environment = each.key
    Owner       = each.value.owner
    CreatedBy   = "Terraform for_each demo"
  }
}
