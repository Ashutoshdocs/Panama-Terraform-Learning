output "input_environment" {
  value = var.environment
}

output "normalized_environment" {
  value = local.environment
}

output "resource_group_name" {
  value = local.resource_group_name
}

output "vnet_name" {
  value = local.vnet_name
}

output "common_tags" {
  value = local.common_tags
}

output "environment_class" {
  value = local.environment_class
}

output "stored_demo_values" {
  value = terraform_data.local_demo.output
}
