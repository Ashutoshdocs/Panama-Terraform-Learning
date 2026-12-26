variable "environment" {
  description = "Deployment environment."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "qa", "prod"], lower(var.environment))
    error_message = "environment must be dev, qa, or prod."
  }
}

variable "application" {
  description = "Application short name used in Azure resource names."
  type        = string
  default     = "payments"
}

variable "location" {
  description = "Azure region."
  type        = string
  default     = "Central India"
}

variable "location_code" {
  description = "Lowercase region code for names."
  type        = string
  default     = "centralindia"
}

variable "owner" {
  description = "Owner/team tag."
  type        = string
  default     = "platform-team"
}

variable "vnet_cidr" {
  description = "VNet address range."
  type        = string
  default     = "10.60.0.0/16"
}

variable "subnet_newbits" {
  description = "Additional bits to borrow from the VNet prefix for each subnet."
  type        = number
  default     = 4
}
