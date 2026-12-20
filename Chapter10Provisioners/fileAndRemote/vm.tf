resource "azurerm_linux_virtual_machine" "vm" {
  name                = "docker-vm"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  size                = var.vm_size
  admin_username      = var.username
  admin_password      = var.password

  disable_password_authentication = false

  network_interface_ids = [
    azurerm_network_interface.nic.id
  ]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  # File provisioners copy these files from the machine running Terraform
  # to the Azure VM. They do not copy files from the Azure Portal.
  provisioner "file" {
    source      = "${path.module}/Dockerfile"
    destination = "/home/${var.username}/Dockerfile"

    connection {
      type        = "ssh"
      host        = azurerm_public_ip.pip.ip_address
      user        = var.username
      password    = var.password
      timeout     = "10m"
      script_path = "/tmp/terraform_%RAND%.sh"
    }
  }

  provisioner "file" {
    source      = "${path.module}/index.html"
    destination = "/home/${var.username}/index.html"

    connection {
      type        = "ssh"
      host        = azurerm_public_ip.pip.ip_address
      user        = var.username
      password    = var.password
      timeout     = "10m"
      script_path = "/tmp/terraform_%RAND%.sh"
    }
  }

  provisioner "file" {
    source      = "${path.module}/install.sh"
    destination = "/home/${var.username}/install.sh"

    connection {
      type        = "ssh"
      host        = azurerm_public_ip.pip.ip_address
      user        = var.username
      password    = var.password
      timeout     = "10m"
      script_path = "/tmp/terraform_%RAND%.sh"
    }
  }

  # remote-exec runs commands on the Azure VM after file upload.
  provisioner "remote-exec" {
    inline = [
      "chmod +x /home/${var.username}/install.sh",
      "sudo /home/${var.username}/install.sh"
    ]

    connection {
      type        = "ssh"
      host        = azurerm_public_ip.pip.ip_address
      user        = var.username
      password    = var.password
      timeout     = "15m"
      script_path = "/tmp/terraform_%RAND%.sh"
    }
  }
}
