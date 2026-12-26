
variable "subscription_id" {
  description = "Azure Subscription ID"
  type        = string
}

variable "location" {
  description = "Azure deployment region"
  type        = string
  default     = "Central India"
}

variable "resource_group_name" {
  description = "Azure Resource Group name"
  type        = string
  default     = "rg-terraform-functions-demo"
}

variable "application_instances" {
  description = "Total application instances required"
  type        = number
  default     = 17

  validation {
    condition     = var.application_instances >= 1
    error_message = "Application instances must be at least 1."
  }
}

variable "instances_per_vm" {
  description = "Application instances supported per VM"
  type        = number
  default     = 5

  validation {
    condition     = var.instances_per_vm >= 1
    error_message = "Instances per VM must be at least 1."
  }
}

variable "admin_username" {
  description = "Linux administrator username"
  type        = string
  default     = "azureadmin"
}

variable "admin_password" {
  description = "Linux administrator password"
  type        = string
  sensitive   = true
}
