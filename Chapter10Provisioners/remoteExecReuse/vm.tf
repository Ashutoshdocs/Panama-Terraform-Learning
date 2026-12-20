resource "azurerm_linux_virtual_machine" "vm" {
  name                = "ProvisionerVM"
  computer_name       = "ProvisionerVM"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  size                = "Standard_B1s"
  admin_username      = var.username
  admin_password      = var.password

  disable_password_authentication = false
  network_interface_ids           = [azurerm_network_interface.nic.id]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts"
    version   = "latest"
  }

  depends_on = [
    azurerm_network_interface_security_group_association.assoc,
    azurerm_network_security_rule.ssh,
    azurerm_network_security_rule.http
  ]
}

# The VM is managed separately above. This null_resource is a reusable
# configuration task that can run again without replacing the VM.
resource "null_resource" "configure_vm" {
  depends_on = [
    azurerm_linux_virtual_machine.vm
  ]

  # Reusable trigger pattern:
  # - VM replacement changes vm_id.
  # - Editing either local file changes its hash.
  # - Setting rerun_provisioner_every_apply=true adds a timestamp trigger.
  triggers = {
    vm_id             = azurerm_linux_virtual_machine.vm.id
    install_sh_sha256 = filesha256("${path.module}/install.sh")
    index_html_sha256 = filesha256("${path.module}/index.html")
    always_run        = var.rerun_provisioner_every_apply ? timestamp() : "disabled"
  }

  connection {
    type     = "ssh"
    host     = azurerm_public_ip.pip.ip_address
    user     = var.username
    password = var.password
    timeout  = "10m"
  }

  provisioner "file" {
    source      = "${path.module}/install.sh"
    destination = "/home/${var.username}/install.sh"
  }

  provisioner "file" {
    source      = "${path.module}/index.html"
    destination = "/home/${var.username}/index.html"
  }

  provisioner "remote-exec" {
    inline = [
      "echo 'Waiting for VM SSH service...'",
      "sleep 20",
      "ls -l /home/${var.username}",
      "sed -i 's/\\r$//' /home/${var.username}/install.sh",
      "chmod +x /home/${var.username}/install.sh",
      "bash /home/${var.username}/install.sh",
      "echo 'Terraform Provisioner Successful' > /home/${var.username}/marker.txt",
      "cat /home/${var.username}/marker.txt",
      "hostname",
      "uptime"
    ]
  }

  provisioner "local-exec" {
    command = "echo VM Successfully Configured"
  }
}
