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
variable "admin_ssh_public_key" {
  description = "Contents of an SSH public key (for example, ~/.ssh/id_rsa.pub)."
  type        = string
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
