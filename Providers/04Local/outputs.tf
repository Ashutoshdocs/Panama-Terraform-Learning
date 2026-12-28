output "input_file_content" {
  description = "Content read from the existing sample-input.txt file."
  value       = data.local_file.input.content
}

output "welcome_file_path" {
  description = "Path of the file managed by local_file."
  value       = local_file.welcome.filename
}
