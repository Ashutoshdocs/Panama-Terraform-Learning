output "load_balancer_id" { value = module.lb.load_balancer_id }
output "frontend_ip_configuration_name" { value = module.lb.frontend_ip_configuration_name }
output "backend_address_pool_id" { value = module.lb.backend_address_pool_id }
output "load_balancer_public_ip" { value = module.lb.public_ip_address }
