output "generated_vm_name" {
  value = local.vm_name
}

output "generated_resource_group_name" {
  value = local.resource_group_name
}

output "generated_vnet_name" {
  value = local.vnet_name
}

output "deployment_label" {
  value = local.deployment_label
}

output "generated_tags" {
  value = local.common_tags
}

output "interpolation_result" {
  value = terraform_data.interpolation_demo.output
}
