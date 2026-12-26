terraform {
  required_version = ">= 1.4.0"
}

# LAB 1:
# Here we use input variables directly.
# Notice how the naming expression must be written wherever it is needed.
# In Lab 2, we will move repeated calculations into locals.

resource "terraform_data" "variable_demo" {
  input = {
    resource_group_name = "rg-${lower(var.application)}-${lower(var.environment)}-${lower(var.location_code)}"
    vnet_name           = "vnet-${lower(var.application)}-${lower(var.environment)}-${lower(var.location_code)}"
    environment_tag     = lower(var.environment)
  }
}
