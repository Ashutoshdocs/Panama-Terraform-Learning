resource "azurerm_resource_group" "this" {
  name     = "${var.name_prefix}-fresh-rg"
  location = var.location
}

# Stage 1: Network + two VMs + public IPs + Nginx pages.
module "vm" {
  source               = "../../modules/vm"
  name_prefix          = var.name_prefix
  location             = var.location
  resource_group_name  = azurerm_resource_group.this.name
  admin_username       = var.admin_username
  admin_ssh_public_key = var.admin_ssh_public_key
  vm_size              = var.vm_size
}

# Stage 2: Public Standard Load Balancer with an empty backend pool.
module "lb" {
  source              = "../../modules/lb"
  name_prefix         = var.name_prefix
  location            = var.location
  resource_group_name = azurerm_resource_group.this.name
}

# Stage 3: Attach the VM NICs and create the health probe + forwarding rule.
module "lb_config" {
  source                       = "../../modules/lb_config"
  name_prefix                  = var.name_prefix
  load_balancer_id             = module.lb.load_balancer_id
  frontend_ip_configuration_id = module.lb.frontend_ip_configuration_id
  backend_address_pool_id      = module.lb.backend_address_pool_id
  vm_nic_ids                   = module.vm.vm_nic_ids
}
