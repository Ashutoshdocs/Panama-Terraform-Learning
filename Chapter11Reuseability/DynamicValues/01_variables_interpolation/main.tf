terraform {
  required_version = ">= 1.4.0"
}

locals {
  environment = lower(var.environment)

  # Interpolation combines literal text with variables and locals.
  vm_name             = "vm-${lower(var.application)}-${local.environment}-${lower(var.location_code)}"
  resource_group_name = "rg-${lower(var.application)}-${local.environment}-${lower(var.location_code)}"
  vnet_name           = "vnet-${lower(var.application)}-${local.environment}"

  common_tags = {
    application = var.application
    environment = local.environment
    owner       = var.owner
    managed_by  = "Terraform"
  }

  # Illustrates string interpolation with multiple values.
  deployment_label = "${var.application}-${local.environment}-${var.location_code}-deployment"
}

resource "terraform_data" "interpolation_demo" {
  input = {
    vm_name             = local.vm_name
    resource_group_name = local.resource_group_name
    vnet_name           = local.vnet_name
    deployment_label    = local.deployment_label
    tags                = local.common_tags
  }
}
