variable "subscription_id" {
  type        = string
  description = "Azure subscription ID."
}

variable "resource_group_name" {
  type    = string
  default = "rg-tf-secret-protection-demo"
}

variable "location" {
  type    = string
  default = "Central India"
}

variable "sql_server_name" {
  type        = string
  description = "Globally unique Azure SQL logical server name: lowercase letters, numbers and hyphens."
}

variable "sql_admin_login" {
  type    = string
  default = "sqladminuser"
}

variable "sql_admin_password" {
  type        = string
  description = "Demo-only SQL administrator password."
  sensitive   = true
}
