terraform {
  required_version = ">= 1.4.0"
}

# LAB 2:
# Variables are external inputs.
# Locals derive values from those inputs and provide reusable names/tags.

locals {
  # Normalize input once so DEV, Dev, and dev become dev.
  environment = lower(var.environment)

  # Build each name once, rather than repeating the expression.
  resource_group_name = "rg-${lower(var.application)}-${local.environment}-${lower(var.location_code)}"
  vnet_name           = "vnet-${lower(var.application)}-${local.environment}-${lower(var.location_code)}"

  # One tag map can be reused by many Azure resources.
  common_tags = {
    Environment = local.environment
    Application = var.application
    Owner       = var.owner
    ManagedBy   = "Terraform"
  }

  # Locals can calculate values conditionally too.
  environment_class = local.environment == "prod" ? "production" : "non-production"
}

resource "terraform_data" "local_demo" {
  input = {
    resource_group_name = local.resource_group_name
    vnet_name           = local.vnet_name
    common_tags         = local.common_tags
    environment_class   = local.environment_class
  }
}
