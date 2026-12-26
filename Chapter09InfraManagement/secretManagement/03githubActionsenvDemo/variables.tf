variable "subscription_id" {
  type        = string
  description = "Azure subscription ID."
}

variable "resource_group_name" {
  type    = string
  default = "rg-gha-secret-demo"
}

variable "location" {
  type    = string
  default = "Central India"
}

variable "name_prefix" {
  type        = string
  description = "Lowercase, globally unique-enough prefix used for resource names."
  default     = "ghasecretdemo"
}

variable "vm_size" {
  type    = string
  default = "Standard_B2s"
}

variable "admin_username" {
  type    = string
  default = "azureuser"
}

variable "admin_password" {
  type        = string
  description = "Provided at runtime from GitHub Actions Secrets."
  sensitive   = true
}

variable "ssh_allowed_cidr" {
  type        = string
  description = "Public IPv4 CIDR allowed to SSH, e.g. 203.0.113.10/32. Do not use *."
}
