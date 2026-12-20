variable "subscription_id" {
  description = "Azure subscription ID used by the AzureRM provider."
  type        = string
}

variable "location" {
  description = "Azure region for the lab resources."
  type        = string
  default     = "Central India"
}

variable "resource_group" {
  description = "Name of the resource group."
  type        = string
  default     = "terraform-docker-rg"
}

variable "username" {
  description = "Linux VM administrator username."
  type        = string
  default     = "azureuser"
}

variable "password" {
  description = "Linux VM administrator password. Use a strong lab-only password."
  type        = string
  sensitive   = true
}

variable "ssh_source_address_prefix" {
  description = "Public IPv4 CIDR allowed to SSH to the VM, e.g. 203.0.113.10/32."
  type        = string
}

variable "vm_size" {
  description = "Azure VM size."
  type        = string
  default     = "Standard_B2s"
}
