output "calculated_values" {
  value       = terraform_data.variable_demo.output
  description = "Values calculated directly from input variables."
}

output "environment_input" {
  value = var.environment
}
