terraform {
  required_version = ">= 1.4.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.0.0, < 5.0.0"
    }
  }
}

variable "subscription_id" {
  type        = string
  description = "Azure subscription ID."
}

variable "environment" {
  type    = string
  default = "PROD"
}

variable "application" {
  type    = string
  default = "PaymentsAPI"
}

variable "location_code" {
  type    = string
  default = "CentralIndia"
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}

locals {
  # Resource Group names are standardized to lowercase.
  resource_group_name = join("-", [
    lower(var.environment),
    lower(var.application),
    lower(replace(var.location_code, " ", "")),
    "rg"
  ])

  name_uppercase = upper(var.application)
  name_lowercase = lower(var.application)
  replaced_value = replace("payments-api-old", "old", "new")
  demo_encoded    = base64encode("Azure Terraform Functions")

  common_tags = {
    environment = lower(var.environment)
    application = var.application
    managed_by  = "Terraform"
    purpose     = "Built-in functions training"
  }
}

resource "azurerm_resource_group" "demo" {
  name     = local.resource_group_name
  location = var.location_code
  tags     = local.common_tags
}

output "resource_group_name" {
  value = azurerm_resource_group.demo.name
}

output "resource_group_id" {
  value = azurerm_resource_group.demo.id
}

output "uppercase_application" {
  value = local.name_uppercase
}

output "lowercase_application" {
  value = local.name_lowercase
}

output "replace_example" {
  value = local.replaced_value
}

output "base64_encoded_demo_text" {
  value       = local.demo_encoded
  description = "Encoding only; not encryption."
}

output "resource_group_tags" {
  value = azurerm_resource_group.demo.tags
}
