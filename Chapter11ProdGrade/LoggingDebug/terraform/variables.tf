variable "resource_group_name" {
  description = "Name of the resource group for the logging lab."
  type        = string
  default     = "rg-terraform-logging-lab"
}

variable "location" {
  description = "Azure region for the lab resources."
  type        = string
  default     = "Central India"
}

variable "storage_prefix" {
  description = "Lowercase alphanumeric prefix for the globally unique storage account name."
  type        = string
  default     = "tfloglab"
}
