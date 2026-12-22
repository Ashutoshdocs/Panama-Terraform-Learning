terraform {
  required_version = ">= 1.4.0"
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

variable "environment" {
  description = "Deployment environment."
  type        = string
  default     = "dev"
}

variable "approved_environments" {
  description = "Environments allowed by this teaching example."
  type        = list(string)
  default     = ["dev", "test", "prod"]
}

resource "local_file" "deployment_marker" {
  filename = "${path.module}/deployment-${var.environment}.txt"
  content  = "Deployment environment: ${var.environment}\n"

  lifecycle {
    precondition {
      condition     = contains(var.approved_environments, var.environment)
      error_message = "The environment must be one of: dev, test, prod."
    }

    postcondition {
      condition     = self.filename != ""
      error_message = "The generated deployment marker must have a non-empty filename."
    }
  }
}

output "deployment_file" {
  value = local_file.deployment_marker.filename
}
