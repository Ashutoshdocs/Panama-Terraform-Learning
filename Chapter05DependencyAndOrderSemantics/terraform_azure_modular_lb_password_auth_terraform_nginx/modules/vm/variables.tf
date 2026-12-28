variable "name_prefix" {
  description = "Prefix used to name resources."
  type        = string
}
variable "location" { type = string }
variable "resource_group_name" { type = string }
variable "admin_username" {
  type    = string
  default = "azureuser"
}
variable "admin_password" {
  description = "Strong local administrator password for both Linux VMs."
  type        = string
  sensitive   = true
}
variable "vm_size" {
  type    = string
  default = "Standard_B2s"
}
variable "vnet_address_space" {
  type    = list(string)
  default = ["10.20.0.0/16"]
}
variable "subnet_address_prefixes" {
  type    = list(string)
  default = ["10.20.1.0/24"]
}
