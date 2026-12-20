output "public_ip" {
  description = "Public IP address assigned to the Linux VM."
  value       = azurerm_public_ip.pip.ip_address
}

output "username" {
  description = "VM administrator username retrieved from Key Vault."
  value       = data.azurerm_key_vault_secret.username.value
  sensitive   = true
}

# Sensitive outputs are masked in normal CLI output, but secret values may
# still be present in Terraform state. Protect the state file/backend.
output "password" {
  description = "VM administrator password retrieved from Key Vault."
  value       = data.azurerm_key_vault_secret.password.value
  sensitive   = true
}
