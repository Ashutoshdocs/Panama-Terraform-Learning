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

variable "admin_username" {\n  type    = string\n  default = "azureuser"\n}
variable "admin_password" {
  description = "Strong local administrator password for both Linux VMs."
  type        = string
  sensitive   = true
}
variable "vm_size" {\n  type    = string\n  default = "Standard_B2s"\n}
