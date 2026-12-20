# Provider configuration for Azure Subscription 1
provider "azurerm" {
  alias           = "mysub"
  subscription_id = var.sub1_subscription_id
  tenant_id       = var.sub1_tenant_id
  client_id       = var.sub1_client_id
  client_secret   = var.sub1_client_secret

  features {}
}

# Provider configuration for Azure Subscription 2
provider "azurerm" {
  alias           = "mysecondsub"
  subscription_id = var.sub2_subscription_id
  tenant_id       = var.sub2_tenant_id
  client_id       = var.sub2_client_id
  client_secret   = var.sub2_client_secret

  features {}
}
