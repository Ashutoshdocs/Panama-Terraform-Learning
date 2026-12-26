variable "environment" {
  description = "Environment name."
  type        = string
  default     = "dev"
}

variable "application" {
  description = "Application short name."
  type        = string
  default     = "orders"
}

variable "location" {
  description = "Azure region for the resources."
  type        = string
  default     = "Central India"
}

variable "location_code" {
  description = "Short lowercase region code used in resource names."
  type        = string
  default     = "centralindia"
}

variable "owner" {
  description = "Owner tag value."
  type        = string
  default     = "cloud-team"
}

variable "address_space" {
  description = "VNet address space."
  type        = list(string)
  default     = ["10.40.0.0/16"]
}
