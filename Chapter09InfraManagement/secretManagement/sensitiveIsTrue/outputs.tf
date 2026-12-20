output "server_name" {
  description = "Random name generated for this practical."
  value       = random_pet.server.id
}

output "username" {
  description = "Demonstrates a sensitive output."
  value       = var.db_username
  sensitive   = true
}

output "password" {
  description = "Demonstrates a sensitive output. This does not remove the value from state."
  value       = var.db_password
  sensitive   = true
}
