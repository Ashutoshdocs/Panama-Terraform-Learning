variable "resource_group_name" {
  description = "Name of the resource group"
  type        = string
  default     = "rg-lifecycle-demo"
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "Central US"
}

variable "storage_account_name" {
  description = "Globally unique, 3-24 lowercase letters and digits. Change this to trigger a replacement."
  type        = string
  default     = "lifecycledemo12345"
}
