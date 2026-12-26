terraform {
  required_version = ">= 1.5.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
  backend "azurerm" {}
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}

data "azurerm_key_vault" "existing" {
  name                = var.key_vault_name
  resource_group_name = var.key_vault_resource_group
}

# Teaching example: Terraform reads the secret value from Azure Key Vault.
# IMPORTANT: if this value is passed into a resource argument, it can still
# be recorded in Terraform state. Key Vault does not magically remove it.
data "azurerm_key_vault_secret" "sql_password" {
  name         = var.key_vault_secret_name
  key_vault_id = data.azurerm_key_vault.existing.id
}

resource "azurerm_resource_group" "demo" {
  name     = var.resource_group_name
  location = var.location
}

resource "azurerm_mssql_server" "demo" {
  name                         = var.sql_server_name
  resource_group_name          = azurerm_resource_group.demo.name
  location                     = azurerm_resource_group.demo.location
  version                      = "12.0"
  administrator_login          = var.sql_admin_login
  administrator_login_password = data.azurerm_key_vault_secret.sql_password.value
  minimum_tls_version           = "1.2"
}

output "sql_server_fqdn" {
  value = azurerm_mssql_server.demo.fully_qualified_domain_name
}

output "key_vault_secret_value" {
  value     = data.azurerm_key_vault_secret.sql_password.value
  sensitive = true
  description = "Sensitive output; redacted in normal CLI output, but value may still exist in state."
}
