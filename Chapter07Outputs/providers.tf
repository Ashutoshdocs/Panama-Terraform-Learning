# Login: run `az login` first.
# azurerm 4.x needs a subscription ID - set it once per terminal:
#   PowerShell: $env:ARM_SUBSCRIPTION_ID = (az account show --query id -o tsv)
#   bash:       export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)
provider "azurerm" {
  features {}
}
