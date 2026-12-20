resource "random_password" "vm_password" {

  length  = 18
  special = true

}

resource "azurerm_linux_virtual_machine" "vm" {

  name                = var.vm_name
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  size                = "Standard_B2s"

  admin_username = var.admin_username
  admin_password = random_password.vm_password.result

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

    offer = "0001-com-ubuntu-server-jammy"

    sku = "22_04-lts"

    version = "latest"

  }

}

resource "local_file" "inventory" {

  filename = "${path.module}/generated/inventory.ini"

  content = templatefile("${path.module}/inventory.tpl",{

    ip=azurerm_public_ip.pip.ip_address

    username=var.admin_username

    password=random_password.vm_password.result

  })

}

resource "local_file" "report" {

 filename="${path.module}/generated/deployment-report.txt"

 content=<<EOF

Deployment Successful

VM Name : ${azurerm_linux_virtual_machine.vm.name}

Public IP : ${azurerm_public_ip.pip.ip_address}

Username : ${var.admin_username}

Password : ${random_password.vm_password.result}

EOF

}

resource "null_resource" "validation" {

depends_on=[

azurerm_linux_virtual_machine.vm,

local_file.inventory,

local_file.report

]

provisioner "local-exec" {

command="powershell -ExecutionPolicy Bypass -File ./scripts/validate.ps1"

}

}
