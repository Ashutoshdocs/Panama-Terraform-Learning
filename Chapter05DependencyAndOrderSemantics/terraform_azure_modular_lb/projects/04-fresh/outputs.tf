output "vm1_url" { value = module.vm.vm_urls["vm1"] }
output "vm2_url" { value = module.vm.vm_urls["vm2"] }
output "load_balancer_url" {
  value = "http://${module.lb.public_ip_address}"
}
output "vm_public_ips" { value = module.vm.vm_public_ips }
output "load_balancer_public_ip" { value = module.lb.public_ip_address }
output "backend_pool_id" { value = module.lb.backend_address_pool_id }
output "load_balancing_rule_id" { value = module.lb_config.load_balancing_rule_id }
