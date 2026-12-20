variable "subscription_id" {
  description = "Azure subscription ID used for this demo."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the demo Resource Group."
  type        = string
  default     = "rg-terraform-idempotency-demo"
}

variable "location" {
  description = "Azure region for the Resource Group."
  type        = string
  default     = "Central India"
}

variable "environment" {
  description = "Environment tag value."
  type        = string
  default     = "Demo"
}
