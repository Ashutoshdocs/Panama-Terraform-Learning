variable "subscription_id" {
  description = "Azure subscription ID used for this demo."
  type        = string
}

variable "location" {
  description = "Azure region for the resource groups."
  type        = string
  default     = "Central India"
}

variable "name_prefix" {
  description = "Short unique prefix for the resource group names."
  type        = string
  default     = "tf-count-demo"
}

variable "environment_names" {
  description = "List of environment labels. count creates one instance per list item."
  type        = list(string)
  default     = ["dev", "qa", "prod"]
}
