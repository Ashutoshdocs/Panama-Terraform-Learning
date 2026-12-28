variable "subscription_id" {
  description = "Azure subscription ID."
  type        = string
}
variable "location" {
  type    = string
  default = "Central India"
}
variable "name_prefix" {
  type    = string
  default = "tfmodlab"
}

variable "load_balancer_id" { type = string }
variable "frontend_ip_configuration_name" { type = string }
variable "backend_address_pool_id" { type = string }
variable "vm1_nic_id" { type = string }
variable "vm2_nic_id" { type = string }
