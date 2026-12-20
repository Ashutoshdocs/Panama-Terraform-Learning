variable "subscription_id" {
  description = "Azure subscription ID."
  type        = string
}

variable "location" {
  description = "Azure region for the practical."
  type        = string
  default     = "Central India"
}

variable "username" {
  description = "Linux VM administrator username. This practical expects azureuser."
  type        = string
  default     = "azureuser"

  validation {
    condition     = var.username == "azureuser"
    error_message = "The supplied install.sh expects the remote home directory /home/azureuser."
  }
}

variable "password" {
  description = "Strong, unique lab-only Linux VM password."
  type        = string
  sensitive   = true
}

variable "ssh_source_address_prefix" {
  description = "Public IPv4 CIDR allowed to SSH, e.g. 203.0.113.10/32."
  type        = string
}

variable "rerun_provisioner_every_apply" {
  description = "When true, timestamp() causes the null_resource to be replaced on every apply."
  type        = bool
  default     = false
}
