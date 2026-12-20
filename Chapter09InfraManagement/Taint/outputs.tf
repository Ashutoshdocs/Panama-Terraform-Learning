output "demo_resource_id" {
  description = "ID of the terraform_data resource."
  value       = terraform_data.demo.id
}

output "demo_input" {
  description = "Input data stored by the demo resource."
  value       = terraform_data.demo.output
}
