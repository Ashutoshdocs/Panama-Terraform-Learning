terraform {
  required_version = ">= 1.4.0"
}

variable "configuration_revision" {
  description = "Change this value to simulate a configuration revision."
  type        = string
  default     = "revision-1"
}

resource "terraform_data" "configuration" {
  input = var.configuration_revision
}

resource "terraform_data" "application" {
  input = "Application deployment marker"

  lifecycle {
    replace_triggered_by = [
      terraform_data.configuration
    ]
  }
}

output "configuration_value" {
  value = terraform_data.configuration.output
}

output "application_id" {
  value = terraform_data.application.id
}
