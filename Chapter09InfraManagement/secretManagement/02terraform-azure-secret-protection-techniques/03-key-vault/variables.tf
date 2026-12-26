variable "subscription_id" {
  type        = string
  description = "Azure subscription ID."
}

variable "resource_group_name" {
  type    = string
  default = "rg-tf-secret-kv-demo"
}

variable "location" {
  type    = string
  default = "Central India"
}

variable "sql_server_name" {
  type        = string
  description = "Globally unique Azure SQL logical server name."
}

variable "sql_admin_login" {
  type    = string
  default = "sqladminuser"
}

variable "key_vault_name" {
  type        = string
  description = "Existing Azure Key Vault name."
}

variable "key_vault_resource_group" {
  type        = string
  description = "Resource group containing the Key Vault."
}

variable "key_vault_secret_name" {
  type        = string
  default     = "sql-admin-password"
  description = "Name of the secret stored in Key Vault."
}
