variable "subscription_id" {
  description = "Azure subscription ID."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
  default     = "Central India"
}

variable "resource_group_name" {
  description = "Name of the Resource Group to create."
  type        = string
  default     = "localexec-demo-rg"
}

variable "public_ip_name" {
  description = "Name of the Standard Public IP to create."
  type        = string
  default     = "ungabunga"
}
