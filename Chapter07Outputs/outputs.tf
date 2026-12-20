# -----------------------------------------------------------------------------
# 1. Simple outputs: one attribute each
# -----------------------------------------------------------------------------
output "resource_group_name" {
  description = "Name of the resource group"
  value       = azurerm_resource_group.rg.name
}

output "location" {
  description = "Deployment location"
  value       = azurerm_resource_group.rg.location
}

output "container_name" {
  description = "Blob container name"
  value       = azurerm_storage_container.container.name
}

# -----------------------------------------------------------------------------
# 2. Values Azure/Terraform decide: "(known after apply)" in the plan
# -----------------------------------------------------------------------------
output "storage_account_name" {
  description = "Final storage account name (prefix + random suffix)"
  value       = azurerm_storage_account.storage.name
}

output "storage_account_id" {
  description = "Full Azure resource ID"
  value       = azurerm_storage_account.storage.id
}

output "primary_blob_endpoint" {
  description = "Blob service URL"
  value       = azurerm_storage_account.storage.primary_blob_endpoint
}

# -----------------------------------------------------------------------------
# 3. Built from several values (string interpolation)
# -----------------------------------------------------------------------------
output "container_url" {
  description = "URL of the container"
  value       = "${azurerm_storage_account.storage.primary_blob_endpoint}${azurerm_storage_container.container.name}"
}

# -----------------------------------------------------------------------------
# 4. A map/object: group related values in one output
# -----------------------------------------------------------------------------
output "storage_summary" {
  description = "Key facts about the storage account"
  value = {
    name        = azurerm_storage_account.storage.name
    tier        = azurerm_storage_account.storage.account_tier
    replication = azurerm_storage_account.storage.account_replication_type
    location    = azurerm_storage_account.storage.location
  }
}

# -----------------------------------------------------------------------------
# 5. Sensitive: hidden on screen, still readable on purpose, stored in state
#    primary_access_key is marked sensitive by the provider, so Terraform
#    REFUSES to output it unless we also write sensitive = true.
# -----------------------------------------------------------------------------
output "primary_access_key" {
  description = "Storage account key (secret!)"
  value       = azurerm_storage_account.storage.primary_access_key
  sensitive   = true
}
