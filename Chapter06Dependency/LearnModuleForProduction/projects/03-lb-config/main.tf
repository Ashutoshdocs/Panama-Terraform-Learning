module "lb_config" {
  source                        = "../../modules/lb_config"
  name_prefix                   = var.name_prefix
  load_balancer_id              = var.load_balancer_id
  frontend_ip_configuration_name  = var.frontend_ip_configuration_name
  backend_address_pool_id       = var.backend_address_pool_id
  vm_nic_ids = {
    vm1 = var.vm1_nic_id
    vm2 = var.vm2_nic_id
  }
}
