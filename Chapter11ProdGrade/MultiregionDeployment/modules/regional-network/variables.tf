variable "environment" {
  description = "Environment name used in resource names."
  type        = string
}

variable "region_key" {
  description = "Short region key used in resource names."
  type        = string
}

variable "location" {
  description = "Azure region for this deployment."
  type        = string
}

variable "address_space" {
  description = "VNet address space."
  type        = list(string)
}

variable "subnet_prefix" {
  description = "Subnet CIDR prefix."
  type        = string
}
