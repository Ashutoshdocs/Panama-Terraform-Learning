variable "application" {
  description = "Application short name used in resource names."
  type        = string
  default     = "payments"
}

variable "environment" {
  description = "Deployment environment: dev, qa, or prod."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "qa", "prod"], lower(var.environment))
    error_message = "environment must be dev, qa, or prod."
  }
}

variable "location_code" {
  description = "Short location code used in names."
  type        = string
  default     = "centralindia"
}

variable "owner" {
  description = "Team or owner tag."
  type        = string
  default     = "platform-team"
}
