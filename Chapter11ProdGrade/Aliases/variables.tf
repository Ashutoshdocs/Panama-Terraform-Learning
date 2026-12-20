variable "sub1_subscription_id" {
  description = "Subscription ID for the first Azure subscription."
  type        = string
}

variable "sub1_tenant_id" {
  description = "Microsoft Entra tenant ID for the first service principal."
  type        = string
}

variable "sub1_client_id" {
  description = "Application (client) ID for the first service principal."
  type        = string
}

variable "sub1_client_secret" {
  description = "Client secret for the first service principal."
  type        = string
  sensitive   = true
}

variable "sub2_subscription_id" {
  description = "Subscription ID for the second Azure subscription."
  type        = string
}

variable "sub2_tenant_id" {
  description = "Microsoft Entra tenant ID for the second service principal."
  type        = string
}

variable "sub2_client_id" {
  description = "Application (client) ID for the second service principal."
  type        = string
}

variable "sub2_client_secret" {
  description = "Client secret for the second service principal."
  type        = string
  sensitive   = true
}
