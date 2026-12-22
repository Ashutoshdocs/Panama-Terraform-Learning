terraform {
  required_version = ">= 1.4.0"
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

variable "release_name" {
  description = "Name of the release artifact. Change this to force a new file."
  type        = string
  default     = "release-v1.txt"
}

resource "local_file" "release" {
  filename = "${path.module}/${var.release_name}"
  content  = "This file represents the currently deployed release.\n"

  lifecycle {
    create_before_destroy = true
  }
}

output "created_file" {
  value = local_file.release.filename
}
