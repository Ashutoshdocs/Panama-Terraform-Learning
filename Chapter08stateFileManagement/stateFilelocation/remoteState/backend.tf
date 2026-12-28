terraform {
  backend "azurerm" {
    resource_group_name  = "tfstate12345"
    storage_account_name = "tfstateblaze"
    container_name       = "tfstate"
    key                  = "terraform.tfstate"

    # Authenticate to the backend using Azure CLI + Microsoft Entra ID.
    use_cli          = true
    use_azuread_auth = true
  }
}
