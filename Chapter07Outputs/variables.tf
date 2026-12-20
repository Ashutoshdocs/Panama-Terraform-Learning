variable "resource_group_name" {
  description = "Name of the resource group"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
}

variable "storage_account_prefix" {
  description = "Start of the storage account name; Terraform adds 6 random characters"
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{3,18}$", var.storage_account_prefix))
    error_message = "Use 3-18 lowercase letters or digits only."
  }
}

variable "container_name" {
  description = "Name of the blob container"
  type        = string
}
