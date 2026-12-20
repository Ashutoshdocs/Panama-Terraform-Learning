output "public_ip" {
  description = "Public IP address of the Azure VM."
  value       = azurerm_public_ip.pip.ip_address
}

output "website_url" {
  description = "Nginx website URL."
  value       = "http://${azurerm_public_ip.pip.ip_address}"
}

output "ssh_command" {
  description = "SSH command for the Linux VM."
  value       = "ssh ${var.username}@${azurerm_public_ip.pip.ip_address}"
}
