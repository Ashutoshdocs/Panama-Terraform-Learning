output "public_ip" {
  description = "Public IP address assigned to the Azure Linux VM."
  value       = azurerm_public_ip.pip.ip_address
}

output "application_url" {
  description = "Open this URL to view the Nginx page served from the Docker container."
  value       = "http://${azurerm_public_ip.pip.ip_address}:30080"
}

output "ssh_command" {
  description = "SSH command to connect to the Linux VM."
  value       = "ssh ${var.username}@${azurerm_public_ip.pip.ip_address}"
}
