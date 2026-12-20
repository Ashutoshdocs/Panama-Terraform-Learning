# Import only the VM object. Terraform 1.5+ import block.
# Generate a starting resource configuration with:
# terraform plan -generate-config-out=generated.tf
import {
  to = azurerm_linux_virtual_machine.vm
  id = "/subscriptions/${var.subscription_id}/resourceGroups/${var.resource_group_name}/providers/Microsoft.Compute/virtualMachines/${var.vm_name}"
}
