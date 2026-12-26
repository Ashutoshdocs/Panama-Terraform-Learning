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
  administrator_login_password = var.sql_admin_password
  minimum_tls_version           = "1.2"
}

output "sql_server_fqdn" {
  value       = azurerm_mssql_server.demo.fully_qualified_domain_name
  description = "Azure SQL logical server FQDN."
}

output "sql_admin_password" {
  value       = var.sql_admin_password
  sensitive   = true
  description = "Sensitive output: normally redacted in CLI output."
}
