# PHASE 1: Resource is initially declared in the root module.
# Create it and record this address in Terraform state:
# azurerm_resource_group.rg

resource "azurerm_resource_group" "rg" {
  name     = "RG-StateMove-Demo3"
  location = "Central India"
}

# PHASE 2:
# After the first apply, replace the resource block above with:
#
# module "resource_group" {
#   source = "./modules/rg"
# }
#
# Then run the terraform state mv command documented in README.md.
