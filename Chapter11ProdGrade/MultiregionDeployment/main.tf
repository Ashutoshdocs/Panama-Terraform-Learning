module "regional_network" {
  for_each = var.regions

  source = "./modules/regional-network"

  environment   = var.environment
  region_key    = each.key
  location      = each.value.location
  address_space = each.value.address_space
  subnet_prefix = each.value.subnet_prefix
}
