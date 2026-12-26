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

variable "location" {
  type    = string
  default = "Central India"
}

variable "subnet_names" {
  description = "A list of desired subnet names. Duplicate entries are intentional for the lesson."
  type        = list(string)
  default     = ["web", "app", "web", "data"]
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}

locals {
  # A set removes duplicates. The set is suitable for for_each when
  # each instance is identified by its string value.
  unique_subnet_names = toset(var.subnet_names)

  # Map example: subnet name => CIDR prefix.
  subnet_prefixes = tomap({
    web  = "10.30.1.0/24"
    app  = "10.30.2.0/24"
    data = "10.30.3.0/24"
  })

  unique_names_as_list = tolist(local.unique_subnet_names)
  training_number_text = tostring(12345)
}

resource "azurerm_resource_group" "demo" {
  name     = "tf-functions-foreach-rg"
  location = var.location
}

resource "azurerm_virtual_network" "demo" {
  name                = "tf-functions-foreach-vnet"
  address_space       = ["10.30.0.0/16"]
  location            = azurerm_resource_group.demo.location
  resource_group_name = azurerm_resource_group.demo.name
}

# Use a map for_each because each subnet needs a name and a CIDR value.
# The keys are unique; the sample input list is converted to a set first
# to demonstrate duplicate removal.
resource "azurerm_subnet" "demo" {
  for_each = {
    for subnet_name in local.unique_subnet_names :
    subnet_name => local.subnet_prefixes[subnet_name]
  }

  name                 = "${each.key}-snet"
  resource_group_name  = azurerm_resource_group.demo.name
  virtual_network_name = azurerm_virtual_network.demo.name
  address_prefixes     = [each.value]
}

output "input_subnet_names" {
  value = var.subnet_names
}

output "unique_subnet_names" {
  value = local.unique_subnet_names
}

output "unique_names_as_list" {
  value       = local.unique_names_as_list
  description = "List conversion from a set; ordering is not guaranteed."
}

output "training_number_as_string" {
  value = local.training_number_text
}

output "created_subnet_ids" {
  value = { for key, subnet in azurerm_subnet.demo : key => subnet.id }
}
