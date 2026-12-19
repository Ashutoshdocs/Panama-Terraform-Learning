terraform {
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

provider "local" {}

# One file. Its content comes from whichever variables file was used
# when the plan was created (terraform.tfvars, dev.tfvars or prod.tfvars).
resource "local_file" "demo" {
  filename = "student.txt"
  content  = var.message
}

output "message_in_file" {
  value = local_file.demo.content
}
