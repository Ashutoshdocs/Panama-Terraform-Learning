# ---------------- Values that change per run / environment ----------------

variable "resource_group_name" {
  description = "Enter Azure Resource Group Name"
  type        = string
  # No default -> Terraform PROMPTS if no other source sets it
}

variable "location" {
  description = "Enter Azure Region"
  type        = string
  default     = "Central India" # used when no other source sets it
}

# ---------------- Credentials (pass with TF_VAR_ env variables) ----------------

variable "subscription_id" {
  description = "Azure subscription ID"
  type        = string
}

variable "tenant_id" {
  description = "Microsoft Entra tenant ID"
  type        = string
}

variable "client_id" {
  description = "Service principal (app) client ID"
  type        = string
}

variable "client_secret" {
  description = "Service principal client secret"
  type        = string
  sensitive   = true # hidden in plan/apply output
}
