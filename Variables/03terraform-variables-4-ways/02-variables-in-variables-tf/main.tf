# main.tf only USES the variables. They are declared in variables.tf.
# Terraform reads ALL .tf files in the folder together, so the split is just for tidiness.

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

