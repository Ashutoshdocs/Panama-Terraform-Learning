# These data sources LOOK UP existing Azure resources.
# This configuration does not create the Resource Group or Key Vault.
data "azurerm_resource_group" "rg" {
  name = var.resource_group_name
}

data "azurerm_key_vault" "kv" {
  name                = var.keyvault_name
  resource_group_name = data.azurerm_resource_group.rg.name
}

# Secret values are read from the existing Key Vault.
data "azurerm_key_vault_secret" "username" {
  name         = "vm-admin-user"
  key_vault_id = data.azurerm_key_vault.kv.id
}

data "azurerm_key_vault_secret" "password" {
  name         = "vm-admin-password"
  key_vault_id = data.azurerm_key_vault.kv.id
}
