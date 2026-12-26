variable "environment" {
  description = "Deployment environment."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "qa", "prod"], lower(var.environment))
    error_message = "Use dev, qa, or prod."
  }
}

variable "application" {
  description = "Application short name."
  type        = string
  default     = "payments"
}

variable "location_code" {
  description = "Short Azure region code."
  type        = string
  default     = "centralindia"
}

variable "owner" {
  description = "Owner/team tag."
  type        = string
  default     = "platform-team"
}
