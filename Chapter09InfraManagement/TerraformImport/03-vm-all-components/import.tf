# Generate initial resource configuration:
# terraform plan -generate-config-out=generated.tf
#
# Review generated.tf. If the VM is Windows, change the VM target to:
# azurerm_windows_virtual_machine.vm
#
# If the NIC has no Public IP, remove the public_ip import block.
# If you do not want to manage the OS disk separately, remove its import block.
import {
  to = azurerm_linux_virtual_machine.vm
  id = var.vm_id
}
import {
  to = azurerm_network_interface.nic
  id = var.nic_id
}
import {
  to = azurerm_virtual_network.vnet
  id = var.vnet_id
}
import {
  to = azurerm_subnet.subnet
  id = var.subnet_id
}
import {
  to = azurerm_network_security_group.nsg
  id = var.nsg_id
}
import {
  to = azurerm_public_ip.pip
  id = var.public_ip_id
}
import {
  to = azurerm_managed_disk.osdisk
  id = var.os_disk_id
}
