terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }

  # Configure this backend only after running scripts/bootstrap-state.sh.
  # See backend.hcl.example and README.md.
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

# A logical Azure SQL server does not provision a database or compute tier.
# The admin password is still a sensitive resource argument and is stored in
# Terraform state so Terraform can manage the resource.
resource "azurerm_mssql_server" "demo" {
  name                         = var.sql_server_name
  resource_group_name          = azurerm_resource_group.demo.name
  location                     = azurerm_resource_group.demo.location
  version                      = "12.0"
  administrator_login          = var.sql_admin_login
  administrator_login_password = var.sql_admin_password

  minimum_tls_version = "1.2"
}

output "sql_server_fqdn" {
  description = "FQDN of the demo Azure SQL logical server."
  value       = azurerm_mssql_server.demo.fully_qualified_domain_name
}

output "sql_admin_password" {
  description = "Demonstration of a sensitive Terraform output."
  value       = var.sql_admin_password
  sensitive   = true
}

# INTENTIONALLY UNSAFE CLASSROOM EXERCISE:
# Uncomment this output to see how an unmarked output can disclose a secret.
# output "sql_admin_password_unsafe" {
#   value = var.sql_admin_password
# }
