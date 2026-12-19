terraform {
  required_version = ">= 1.5"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~>4.0"
    }
  }
}

provider "azurerm" {
  features {}

  # azurerm v4.x needs a subscription ID.
  # Either uncomment the line below, or export ARM_SUBSCRIPTION_ID.
  # subscription_id = "<your-subscription-id>"
}
