
terraform {
  required_version = ">= 1.6.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}


provider "azurerm" {
  features {}
}

resource "azurerm_resource_group" "rg" {
  name     = "rg-acr-public-basic"
  location = "uksouth"
}

module "acr" {
  source              = "../../modules/acr"
  name                = "acrpub${random_string.suffix.result}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  sku                 = "Basic"
  admin_enabled       = false
  tags = {
    env = "dev"
  }
}

resource "random_string" "suffix" {
  length  = 6
  upper   = false
  special = false
}

output "login_server" {
  value = module.acr.login_server
}
