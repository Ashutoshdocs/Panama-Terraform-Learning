# A tiny local module. Providers are inherited from the root module.

variable "team" {
  type = string
}

variable "environment" {
  type = string
}

resource "local_file" "welcome" {
  filename = "${path.root}/output/welcome.txt"
  content  = "Welcome, team ${var.team}! You are in ${var.environment}.\n"
}

output "filename" {
  value = local_file.welcome.filename
}
