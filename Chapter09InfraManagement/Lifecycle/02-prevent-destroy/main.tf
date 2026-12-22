terraform {
  required_version = ">= 1.4.0"
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

resource "local_file" "important_record" {
  filename = "${path.module}/important-record.txt"
  content  = "Important record managed by Terraform.\n"

  lifecycle {
    prevent_destroy = true
  }
}

output "record_path" {
  value = local_file.important_record.filename
}
