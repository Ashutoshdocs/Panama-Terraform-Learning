output "resource_group_name" {
  value = azurerm_resource_group.rg.name
}

output "public_ip_name" {
  value = azurerm_public_ip.pip.name
}

output "public_ip_address" {
  value = azurerm_public_ip.pip.ip_address
}

output "local_log_file" {
  value       = "terraform-log.txt in the directory where Terraform was run"
  description = "The local-exec provisioner writes this file on the Terraform execution machine."
}
