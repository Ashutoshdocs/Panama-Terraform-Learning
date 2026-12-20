variable "subscription_id" {
  description = "Azure subscription ID."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
  default     = "Central India"
}

variable "username" {
  description = "Linux VM administrator username. This lab's install script expects azureuser."
  type        = string
  default     = "azureuser"

  validation {
    condition     = var.username == "azureuser"
    error_message = "For this lab, keep username set to azureuser because install.sh uses /home/azureuser."
  }
}

variable "password" {
  description = "Strong, unique lab-only Linux VM password."
  type        = string
  sensitive   = true
}

variable "ssh_source_address_prefix" {
  description = "Your public IPv4 CIDR for SSH, for example 203.0.113.10/32."
  type        = string
}
