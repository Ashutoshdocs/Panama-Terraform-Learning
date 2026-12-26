variable "subscription_id" {
  type = string
}

variable "key_vault_name" {
  type = string
}

variable "key_vault_resource_group" {
  type = string
}

variable "key_vault_secret_name" {
  type    = string
  default = "terraform-ephemeral-demo"
}
