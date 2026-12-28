variable "server_count" {
  description = "How many server files should exist (desired state)"
  type        = number
  default     = 3

  validation {
    condition     = var.server_count >= 0 && var.server_count <= 10
    error_message = "server_count must be between 0 and 10."
  }
}

variable "environment" {
  description = "Environment label written into every file"
  type        = string
  default     = "dev"
}
