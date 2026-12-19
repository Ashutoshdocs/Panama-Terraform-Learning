output "team_name" {
  description = "The random team name (stable across applies - it lives in state)"
  value       = random_pet.team.id
}

output "server_files" {
  description = "Files Terraform is currently managing"
  value       = local_file.server[*].filename
}

output "welcome_file" {
  value = module.welcome.filename
}
