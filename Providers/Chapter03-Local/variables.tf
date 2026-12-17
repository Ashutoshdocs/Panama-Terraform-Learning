variable "welcome_message" {
  description = "Message written to the welcome file."
  type        = string
  default     = "Hello! This file was created using Terraform Local provider."
}

variable "private_note" {
  description = "Demo-only content for the sensitive file. Do not use real secrets."
  type        = string
  default     = "This is demo-only sensitive content."
  sensitive   = true
}
