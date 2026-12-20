variable "subscription_id" {
  description = "Azure subscription ID used for this deployment."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the existing Azure Resource Group."
  type        = string
}

variable "storage_account_name" {
  description = "Globally unique Azure Storage Account name (3-24 lowercase letters and numbers)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.storage_account_name))
    error_message = "The storage account name must be 3-24 characters and contain only lowercase letters and numbers."
  }
}

variable "environment" {
  description = "Environment tag for the storage account."
  type        = string
  default     = "demo"
}
