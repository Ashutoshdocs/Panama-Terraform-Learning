output "regional_deployments" {
  description = "Resource group, VNet, subnet and location created in each region."
  value = {
    for region, deployment in module.regional_network : region => {
      location            = deployment.location
      resource_group_name = deployment.resource_group_name
      vnet_name           = deployment.vnet_name
      vnet_id             = deployment.vnet_id
      subnet_name         = deployment.subnet_name
      address_space       = deployment.address_space
      subnet_prefix       = deployment.subnet_prefix
    }
  }
}
