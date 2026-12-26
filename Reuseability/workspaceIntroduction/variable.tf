variable "subscription_id" {
  description = "Azure subscription ID. Can be set in each tfvars file or ARM_SUBSCRIPTION_ID."
  type        = string
  default     = null
  nullable    = true
}

variable "application_name" {
  description = "Short application name used in Azure resource names."
  type        = string
  default     = "workspace-demo"
}

variable "location" {
  description = "Azure region for this workspace's resources."
  type        = string
  default     = "Central India"
}

variable "location_code" {
  description = "Short lowercase location code for resource names."
  type        = string
  default     = "centralindia"
}

variable "app_service_sku" {
  description = "Small App Service Plan tier for this demo."
  type        = string
  default     = "B1"
}

variable "storage_replication_type" {
  description = "Storage account replication type."
  type        = string
  default     = "LRS"
}
