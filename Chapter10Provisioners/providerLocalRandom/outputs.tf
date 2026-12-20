output "public_ip" {

  value = azurerm_public_ip.pip.ip_address

}

output "username" {

  value = var.admin_username

}

output "password" {

  value = random_password.vm_password.result

  sensitive = true

}
