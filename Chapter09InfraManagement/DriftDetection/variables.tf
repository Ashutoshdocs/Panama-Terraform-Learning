variable "subscription_id" {
  description = "Azure subscription ID used for this practical."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group managed by Terraform."
  type        = string
  default     = "rg-terraform-drift-demo"
}

variable "location" {
  description = "Azure region."
  type        = string
  default     = "Central India"
}

variable "environment" {
  description = "Environment tag managed by Terraform."
  type        = string
  default     = "training"
}
