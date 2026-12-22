terraform {
  required_version = ">= 1.4.0"
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

resource "local_file" "managed_note" {
  filename        = "${path.module}/managed-note.txt"
  content         = "Content managed by Terraform.\n"
  file_permission = "0644"

  lifecycle {
    ignore_changes = [file_permission]
  }
}

output "managed_file" {
  value = local_file.managed_note.filename
}
