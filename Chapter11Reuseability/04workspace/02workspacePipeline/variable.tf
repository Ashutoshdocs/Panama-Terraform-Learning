variable "subscription_id" {
  description = "Azure subscription ID used by the AzureRM provider."
  type        = string
}

variable "project_name" {
  description = "Short project identifier used in Azure resource names."
  type        = string
  default     = "tf-gha"
}

variable "environment" {
  description = "Environment selected by the GitHub Actions workflow."
  type        = string
  validation {
    condition     = contains(["dev", "prod", "psq"], var.environment)
    error_message = "environment must be dev, prod, or psq."
  }
}

variable "location" {
  description = "Azure region for this environment."
  type        = string
  default     = "Central India"
}

variable "app_service_sku" {
  description = "Small App Service Plan SKU used by this teaching demo."
  type        = string
  default     = "B1"
}

variable "app_name_prefix" {
  description = "Prefix for the globally unique App Service name."
  type        = string
  default     = "panama"
}
