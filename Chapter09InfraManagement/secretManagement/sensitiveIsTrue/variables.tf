variable "db_username" {
  description = "Database administrator username for the secret-handling demonstration."
  type        = string
  sensitive   = true
}

variable "db_password" {
  description = "Database administrator password for the secret-handling demonstration."
  type        = string
  sensitive   = true
  min_length = 12
}
