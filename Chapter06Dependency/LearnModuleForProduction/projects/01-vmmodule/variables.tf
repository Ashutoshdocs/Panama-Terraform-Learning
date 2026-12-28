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
