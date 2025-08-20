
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

resource "random_string" "suffix" {
  length  = 6
  upper   = false
  special = false
}

# Resource Groups
resource "azurerm_resource_group" "acr_rg" {
  name     = "rg-acr-private-premium"
  location = "uksouth"
}

resource "azurerm_resource_group" "net_rg" {
  name     = "rg-acr-private-networking"
  location = "uksouth"
}

resource "azurerm_resource_group" "dns_rg" {
  name     = "rg-acr-private-dns"
  location = "uksouth"
}

# VNet + Subnet for Private Endpoint
resource "azurerm_virtual_network" "vnet" {
  name                = "vnet-acr-private"
  location            = azurerm_resource_group.net_rg.location
  resource_group_name = azurerm_resource_group.net_rg.name
  address_space       = ["10.42.0.0/16"]
}

resource "azurerm_subnet" "pe_subnet" {
  name                 = "snet-pe"
  resource_group_name  = azurerm_resource_group.net_rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.42.1.0/24"]

  # Required for Private Endpoint in v4: string enum
  private_endpoint_network_policies = "Disabled"
}


module "acr" {
  source                               = "../../modules/acr"
  name                                 = "acrpe${random_string.suffix.result}"
  resource_group_name                  = azurerm_resource_group.acr_rg.name
  location                             = azurerm_resource_group.acr_rg.location
  sku                                  = "Premium"
  public_network_access_enabled        = false

  create_private_endpoint              = true
  private_endpoint_subnet_id           = azurerm_subnet.pe_subnet.id

  # Let the module create the DNS zone in this RG
  private_dns_zone_resource_group_name = azurerm_resource_group.dns_rg.name

  tags = {
    env = "prod"
  }
}

output "login_server" {
  value = module.acr.login_server
}

output "private_endpoint_ips" {
  value = module.acr.private_endpoint_ip_addresses
}
