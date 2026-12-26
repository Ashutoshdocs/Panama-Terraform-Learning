variable "subscription_id" {
  description = "Azure subscription ID used by the AzureRM provider."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group for the Azure SQL logical server."
  type        = string
  default     = "rg-tf-secrets-demo"
}

variable "location" {
  description = "Azure region."
  type        = string
  default     = "Central India"
}

variable "sql_server_name" {
  description = "Globally unique Azure SQL logical server name (3-63 chars, lowercase letters/numbers/hyphens)."
  type        = string
}

variable "sql_admin_login" {
  description = "SQL administrator login."
  type        = string
  default     = "sqladminuser"
}

variable "sql_admin_password" {
  description = "Dummy password for this lab only. Do not use a production credential."
  type        = string
  sensitive   = true
}
