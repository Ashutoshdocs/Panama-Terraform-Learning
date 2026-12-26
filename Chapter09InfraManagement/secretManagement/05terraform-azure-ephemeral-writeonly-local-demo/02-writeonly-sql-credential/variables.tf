variable "subscription_id" { type = string }
variable "key_vault_name" { type = string }
variable "key_vault_resource_group" { type = string }
variable "key_vault_secret_name" {
  type    = string
  default = "terraform-ephemeral-demo"
}
variable "resource_group_name" {
  type    = string
  default = "rg-tf-writeonly-demo"
}
variable "location" {
  type    = string
  default = "Central India"
}
variable "sql_server_name" {
  type        = string
  description = "Globally unique lowercase Azure SQL server name."
}
variable "sql_admin_login" {
  type    = string
  default = "sqladminuser"
}
variable "sql_admin_password" {
  type      = string
  sensitive = true
}
variable "job_credential_username" {
  type    = string
  default = "jobuser"
}
variable "password_wo_version" {
  type        = number
  description = "Increment this number whenever the Key Vault secret password changes."
  default     = 1
}
