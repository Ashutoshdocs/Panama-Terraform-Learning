terraform {
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

provider "local" {}

resource "local_file" "demo" {
  filename = var.filename
  content  = var.content
}

output "filename_used" {
  value = var.filename
}

output "content_used" {
  value = var.content
}

