terraform {
  required_version = ">= 1.10.0"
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

# Unlike a normal data source, this is an ephemeral resource.
# The secret value is available only during the Terraform operation.
ephemeral "azurerm_key_vault_secret" "demo" {
  name         = var.key_vault_secret_name
  key_vault_id = data.azurerm_key_vault.existing.id
}

# Demonstration: consume the ephemeral value in a local expression.
# The local inherits the ephemeral nature of its value.
locals {
  runtime_secret_length = length(ephemeral.azurerm_key_vault_secret.demo.value)
}

output "secret_length" {
  value       = local.runtime_secret_length
  description = "Only the length is output; the secret itself is never output."
}
