# Both variables have a DEFAULT, so Terraform never has to ask (prompt) for them.
# Every other source in this demo overrides these defaults.

variable "filename" {
  description = "Name of the file to create"
  type        = string
  default     = "default.txt"
}

variable "content" {
  description = "Text written inside the file"
  type        = string
  default     = "Value came from DEFAULT (variables.tf)"
}
