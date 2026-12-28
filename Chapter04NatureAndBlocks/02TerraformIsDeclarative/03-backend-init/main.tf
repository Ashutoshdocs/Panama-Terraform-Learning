# -----------------------------------------------------------------------------
# Part 3 (optional): what changes in `terraform init` when a BACKEND is set.
#
# In 02-workflow there is no backend block, so Terraform uses the default
# local backend and writes ./terraform.tfstate on apply.
#
# Here we declare a backend explicitly. During init Terraform now also writes
#   .terraform/terraform.tfstate
# That file is NOT your infrastructure state. It is a small cache recording
# WHICH backend this folder is using (type + settings). In real projects the
# backend is usually S3, azurerm, gcs or HCP Terraform - same idea.
# -----------------------------------------------------------------------------

terraform {
  required_version = ">= 1.5.0"

  backend "local" {
    # The real state will live here instead of ./terraform.tfstate
    path = "state/demo.tfstate"
  }

  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

resource "random_id" "build" {
  byte_length = 4
}

output "build_id" {
  value = random_id.build.hex
}
