
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }

  backend "azurerm" {
    use_oidc         = true
    use_azuread_auth = true
  }
}

provider "azurerm" {
  features {}
}

# 1. Resource Group
resource "azurerm_resource_group" "demo" {
  name     = "rg-github-actions-demo"
  location = "Central India"

  tags = {
    Environment = "Learning"
    ManagedBy   = "GitHub-Actions-Terraform"
  }
}

# 2. Virtual Network
resource "azurerm_virtual_network" "demo" {
  name                = "vnet-github-actions-demo"
  location            = azurerm_resource_group.demo.location
  resource_group_name = azurerm_resource_group.demo.name
  address_space       = ["10.0.0.0/16"]

  tags = {
    Environment = "Learning"
    ManagedBy   = "GitHub-Actions-Terraform"
  }
}

# 3. Subnet
resource "azurerm_subnet" "demo" {
  name                 = "snet-web"
  resource_group_name  = azurerm_resource_group.demo.name
  virtual_network_name = azurerm_virtual_network.demo.name
  address_prefixes     = ["10.0.1.0/24"]
}

# 4. Network Security Group
resource "azurerm_network_security_group" "demo" {
  name                = "nsg-github-actions-demo"
  location            = azurerm_resource_group.demo.location
  resource_group_name = azurerm_resource_group.demo.name

  # Allow HTTP
  security_rule {
    name                       = "Allow-HTTP"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  # Allow HTTPS
  security_rule {
    name                       = "Allow-HTTPS"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  tags = {
    Environment = "Learning"
    ManagedBy   = "GitHub-Actions-Terraform"
  }
}

# 5. Associate NSG with Subnet
resource "azurerm_subnet_network_security_group_association" "demo" {
  subnet_id                 = azurerm_subnet.demo.id
  network_security_group_id = azurerm_network_security_group.demo.id
}

# Outputs
output "resource_group_name" {
  value = azurerm_resource_group.demo.name
}

output "vnet_name" {
  value = azurerm_virtual_network.demo.name
}

output "vnet_address_space" {
  value = azurerm_virtual_network.demo.address_space
}

output "subnet_name" {
  value = azurerm_subnet.demo.name
}

output "nsg_name" {
  value = azurerm_network_security_group.demo.name
}
