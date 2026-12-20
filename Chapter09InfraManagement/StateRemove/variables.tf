variable "subscription_id" {
  description = "Azure subscription ID."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group created by this lab."
  type        = string
  default     = "rg-terraform-state-rm-demo"
}

variable "location" {
  description = "Azure region."
  type        = string
  default     = "Central India"
}
