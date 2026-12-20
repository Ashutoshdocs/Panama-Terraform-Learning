variable "location" {
  description = "Azure region for the Resource Group and NSG."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the Resource Group managed by this Terraform configuration."
  type        = string
}

variable "nsg_name" {
  description = "Name of the Network Security Group managed by this Terraform configuration."
  type        = string
}
