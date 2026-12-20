variable "subscription_id" {
  description = "Azure subscription ID for all regional deployments."
  type        = string
}

variable "environment" {
  description = "Environment name used in resource naming."
  type        = string
  default     = "demo"
}

variable "regions" {
  description = "Map of Azure regions and their VNet address spaces."
  type = map(object({
    location      = string
    address_space = list(string)
    subnet_prefix = string
  }))

  default = {
    centralindia = {
      location      = "Central India"
      address_space = ["10.10.0.0/16"]
      subnet_prefix = "10.10.1.0/24"
    }
    eastus = {
      location      = "East US"
      address_space = ["10.20.0.0/16"]
      subnet_prefix = "10.20.1.0/24"
    }
    westeurope = {
      location      = "West Europe"
      address_space = ["10.30.0.0/16"]
      subnet_prefix = "10.30.1.0/24"
    }
  }
}
