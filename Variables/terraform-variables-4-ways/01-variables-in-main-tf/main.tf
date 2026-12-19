# Everything in ONE file: provider, variables (with values), resource, outputs.
# Fine for tiny demos; hard to manage as the project grows.

terraform {
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

provider "local" {}

# ---- Variables declared HERE, value given by "default" ----
variable "filename" {
  type    = string
  default = "main-tf.txt"
}

variable "content" {
  type    = string
  default = "Value came from the default in main.tf"
}

# ---- Resource uses the variables ----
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

