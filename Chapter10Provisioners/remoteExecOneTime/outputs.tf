output "public_ip" {
  description = "Public IP address of the Linux VM."
  value       = azurerm_public_ip.pip.ip_address
}

output "website_url" {
  description = "Open this URL to view the Nginx website."
  value       = "http://${azurerm_public_ip.pip.ip_address}"
}

output "ssh_command" {
  description = "SSH command for the VM."
  value       = "ssh ${var.username}@${azurerm_public_ip.pip.ip_address}"
}
