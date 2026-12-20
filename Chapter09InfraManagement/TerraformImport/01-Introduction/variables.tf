variable "location" {
  description = "Azure region used by the existing Resource Group."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the existing Azure Resource Group to import."
  type        = string
}

variable "vnet_name" {
  description = "Name of the existing Virtual Network to import."
  type        = string
}

variable "address_space" {
  description = "Address space configured on the existing Virtual Network."
  type        = list(string)
}
