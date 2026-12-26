resource "azurerm_resource_group" "demo" {
  count = length(var.environment_names)

  name     = "${var.name_prefix}-${var.environment_names[count.index]}"
  location = var.location

  tags = {
    Environment = var.environment_names[count.index]
    CreatedBy   = "Terraform count demo"
  }
}
