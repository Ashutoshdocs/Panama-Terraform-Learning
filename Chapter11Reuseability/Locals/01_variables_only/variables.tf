variable "environment" {
  description = "Deployment environment."
  type        = string
  default     = "dev"
}

variable "application" {
  description = "Application name."
  type        = string
  default     = "payments"
}

variable "location_code" {
  description = "Short Azure region code."
  type        = string
  default     = "centralindia"
}
