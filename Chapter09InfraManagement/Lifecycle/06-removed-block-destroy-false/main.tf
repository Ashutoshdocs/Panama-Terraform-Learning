terraform {
  required_version = ">= 1.7.0"
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

resource "local_file" "handoff_file" {
  filename = "${path.module}/handoff-record.txt"
  content  = "This file will be handed off and left on disk.\n"
}

output "handoff_file_path" {
  value = local_file.handoff_file.filename
}
