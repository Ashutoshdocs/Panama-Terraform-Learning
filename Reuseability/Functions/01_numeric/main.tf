terraform {
  required_version = ">= 1.4.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.0.0, < 5.0.0"
    }
  }
}

variable "subscription_id" {
  description = "Azure subscription ID used by the AzureRM provider."
  type        = string
}

variable "requested_workers" {
  description = "Requested number of worker nodes for a hypothetical Azure workload."
  type        = number
  default     = 5
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}

locals {
  minimum_workers = 2
  maximum_workers = 6

  # Keep the requested value within the permitted range.
  selected_workers = min(max(var.requested_workers, local.minimum_workers), local.maximum_workers)

  # Illustrative calculations for a hypothetical workload.
  rounded_down_capacity = floor(7.8)
  rounded_up_capacity   = ceil(7.2)
}

output "requested_workers" {
  value = var.requested_workers
}

output "selected_workers_within_policy" {
  value       = local.selected_workers
  description = "Requested workers clamped between the configured minimum and maximum."
}

output "max_example" {
  value = max(10, 4, var.requested_workers)
}

output "min_example" {
  value = min(10, 4, var.requested_workers)
}

output "floor_example" {
  value = local.rounded_down_capacity
}

output "ceil_example" {
  value = local.rounded_up_capacity
}
