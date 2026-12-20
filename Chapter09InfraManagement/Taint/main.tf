# Terraform Taint Demonstration
#
# terraform_data is built into Terraform (no external provider required).
# It lets us demonstrate resource replacement without creating billable
# Azure infrastructure.

resource "terraform_data" "demo" {
  input = {
    application = var.application_name
    environment = var.environment
    version     = var.application_version
  }

  # Changing this value forces terraform_data to be replaced.
  triggers_replace = [
    var.replacement_trigger
  ]
}
