variable "subscription_id" {
  description = "Azure subscription ID containing the existing Resource Group and Key Vault."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the existing Resource Group."
  type        = string
}

variable "location" {
  description = "Azure region for the new VM and networking resources."
  type        = string
}

variable "keyvault_name" {
  description = "Name of the existing Key Vault containing the VM credentials."
  type        = string
}

variable "vnet_name" {
  description = "Name for the new Virtual Network."
  type        = string
}

variable "subnet_name" {
  description = "Name for the new subnet."
  type        = string
}

variable "vm_name" {
  description = "Name for the new Linux VM."
  type        = string
}

variable "ssh_source_address_prefix" {
  description = "Public IPv4 address/CIDR allowed to connect to SSH, for example 203.0.113.10/32."
  type        = string
}
