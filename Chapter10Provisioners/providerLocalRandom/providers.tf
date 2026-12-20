terraform {

  required_version = ">=1.6"

  required_providers {

    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~>4.0"
    }

    random = {
      source  = "hashicorp/random"
      version = "~>3.7"
    }

    local = {
      source  = "hashicorp/local"
      version = "~>2.5"
    }

    null = {
      source  = "hashicorp/null"
      version = "~>3.2"
    }

  }

}

provider "azurerm" {
  features {}
}
