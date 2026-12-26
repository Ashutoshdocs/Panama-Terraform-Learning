
output "resource_group_name" {
  value = azurerm_resource_group.rg.name
}

output "virtual_network_name" {
  value = azurerm_virtual_network.vnet.name
}

output "subnet_id" {
  value = azurerm_subnet.subnet.id
}

# Application workload

output "application_instances" {
  value = var.application_instances
}

output "instances_per_vm" {
  value = var.instances_per_vm
}

# FLOOR result

output "complete_batches" {
  description = "Number of complete VM capacity groups"
  value       = local.complete_batches
}

# CEIL result

output "calculated_workers" {
  description = "VMs required to accommodate the workload"
  value       = local.calculated_workers
}

# MAX result

output "workers_after_minimum" {
  description = "Worker count after minimum policy"
  value       = local.workers_after_minimum
}

# MIN result

output "final_deployed_workers" {
  description = "Final VMSS instance count after maximum policy"
  value       = azurerm_linux_virtual_machine_scale_set.workers.instances
}

# Additional calculations

output "total_application_capacity" {
  value = local.total_capacity
}

output "remaining_capacity" {
  value = local.remaining_capacity
}

output "total_vcpus" {
  value = local.total_vcpus
}

output "vmss_id" {
  value = azurerm_linux_virtual_machine_scale_set.workers.id
}
