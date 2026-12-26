terraform {
  required_version = ">= 1.11.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.11.0, < 6.0.0"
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

ephemeral "azurerm_key_vault_secret" "sql_job_password" {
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
  administrator_login_password = var.sql_admin_password
  minimum_tls_version           = "1.2"
}

resource "azurerm_mssql_database" "demo" {
  name      = "sqldb-ephemeral-demo"
  server_id = azurerm_mssql_server.demo.id
  sku_name  = "Basic"
}

resource "azurerm_mssql_job_agent" "demo" {
  name        = "sqljob-ephemeral-demo"
  location    = azurerm_resource_group.demo.location
  database_id = azurerm_mssql_database.demo.id
}

# password_wo is write-only. Terraform sends the value to Azure but does not
# store the password in state. Increment password_wo_version when rotating it.
resource "azurerm_mssql_job_credential" "demo" {
  name                 = "ephemeral-demo-credential"
  job_agent_id         = azurerm_mssql_job_agent.demo.id
  username             = var.job_credential_username
  password_wo          = ephemeral.azurerm_key_vault_secret.sql_job_password.value
  password_wo_version  = var.password_wo_version
}

output "sql_server_fqdn" {
  value = azurerm_mssql_server.demo.fully_qualified_domain_name
}

output "job_credential_id" {
  value = azurerm_mssql_job_credential.demo.id
}
