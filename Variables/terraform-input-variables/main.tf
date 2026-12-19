terraform {
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

# The FILE NAME shows which source Terraform picked.
# When the value changes, Terraform deletes the old file and creates the new one,
# so only ONE .txt file exists at a time: the current winner.
resource "local_file" "precedence_demo" {
  filename = var.filename
  content  = "Terraform selected this path: ${var.filename}"
}

output "selected_filename" {
  value = var.filename
}
