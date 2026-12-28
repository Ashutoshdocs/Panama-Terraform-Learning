terraform {
  backend "azurerm" {
    resource_group_name  = "tfstate12345"
    storage_account_name = "tfstateblaze"
    container_name       = "tfstate"
    key                  = "terraform.tfstate"

    # Use Azure CLI identity and Microsoft Entra ID for Blob data access.
    use_cli          = true
    use_azuread_auth = true
  }
}
