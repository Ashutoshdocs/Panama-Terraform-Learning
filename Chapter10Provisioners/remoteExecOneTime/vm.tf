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

  connection {
    type     = "ssh"
    user     = var.username
    password = var.password
    host     = azurerm_public_ip.pip.ip_address
    timeout  = "10m"
  }

  # FILE PROVISIONER: copies files from the Terraform machine to the VM.
  provisioner "file" {
    source      = "${path.module}/install.sh"
    destination = "/home/${var.username}/install.sh"
  }

  provisioner "file" {
    source      = "${path.module}/index.html"
    destination = "/home/${var.username}/index.html"
  }

  # REMOTE-EXEC: executes commands inside the Azure Linux VM.
  provisioner "remote-exec" {
    inline = [
      "echo '===== Terraform Provisioner Started ====='",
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

  # LOCAL-EXEC: executes on the machine running Terraform, not on the VM.
  provisioner "local-exec" {
    command = "echo VM Successfully Created"
  }

  depends_on = [
    azurerm_network_interface_security_group_association.assoc
  ]
}
