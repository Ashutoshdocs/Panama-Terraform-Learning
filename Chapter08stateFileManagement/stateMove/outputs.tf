# These root outputs are useful after the state has been moved into the module.
# During Phase 1, the module is not yet called, so these are intentionally
# commented out. Uncomment after enabling the module in main.tf.

# output "resource_group_name" {
#   value = module.resource_group.name
# }

# output "resource_group_id" {
#   value = module.resource_group.id
#
# }

# output "resource_group_location" {
#   value = module.resource_group.location
# }
