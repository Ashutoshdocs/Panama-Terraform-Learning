resource "azurerm_resource_group" "demo" {

  # Value comes from terraform.tfvars or dev.tfvars/qa.tfvars/prod.tfvars
  name = var.resource_group_name

  # Hardcoded value
  location = "Central India"

  tags = {
    Environment = var.environment
    Owner       = var.owner
    Project     = var.project
  }

}