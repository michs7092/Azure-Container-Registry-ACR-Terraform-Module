
locals {
  enable_geo = length(var.georeplication_locations) > 0
}

resource "azurerm_container_registry" "this" {
  name                          = var.name
  resource_group_name           = var.resource_group_name
  location                      = var.location
  sku                           = var.sku
  admin_enabled                 = var.admin_enabled
  public_network_access_enabled = var.public_network_access_enabled

  dynamic "network_rule_set" {
    for_each = var.network_rule_set == null ? [] : [1]
    content {
      default_action = var.network_rule_set.default_action
      dynamic "ip_rule" {
        for_each = coalesce(var.network_rule_set.ip_rules, [])
        content {
          action   = "Allow"
          ip_range = ip_rule.value
        }
      }
    }
  }

  # Note: georeplication requires Premium
dynamic "georeplications" {
  for_each = var.georeplication_locations
  content {
    location = georeplications.value
    # optional flags if you need them:
    # zone_redundancy_enabled    = false
    # regional_endpoint_enabled  = false
  }
}


  tags = var.tags
}

# -------- Optional Private Endpoint & DNS (when create_private_endpoint = true) --------

locals {
  vnet_id = var.create_private_endpoint && var.link_vnet_to_private_dns_zone
    ? regexreplace(var.private_endpoint_subnet_id, "/subnets/[^/]+$", "")
    : ""
}


data "azurerm_virtual_network" "pe_vnet" {
  count               = var.create_private_endpoint && var.link_vnet_to_private_dns_zone ? 1 : 0
  name                = data.azurerm_subnet.pe[0].virtual_network_name
  resource_group_name = data.azurerm_subnet.pe[0].resource_group_name
}

# Use existing DNS zone if provided, otherwise create one (recommended to create in a 'shared-dns' RG)
data "azurerm_private_dns_zone" "existing" {
  count               = var.create_private_endpoint && var.private_dns_zone_id != null ? 1 : 0
  name                = var.private_dns_zone_name
  resource_group_name = var.private_dns_zone_resource_group_name
}

resource "azurerm_private_dns_zone" "acr" {
  count               = var.create_private_endpoint && var.private_dns_zone_id == null && var.create_private_dns_zone ? 1 : 0
  name                = var.private_dns_zone_name
  resource_group_name = var.private_dns_zone_resource_group_name
  tags                = var.tags
}

# Choose the DNS zone id to use
locals {
  dns_zone_id = var.create_private_endpoint ? (
    var.private_dns_zone_id != null ? var.private_dns_zone_id :
    (var.create_private_dns_zone ? azurerm_private_dns_zone.acr[0].id : null)
  ) : null
}

resource "azurerm_private_endpoint" "acr" {
  count               = var.create_private_endpoint ? 1 : 0
  name                = "${var.name}-pe"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoint_subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = "${var.name}-pe-conn"
    private_connection_resource_id = azurerm_container_registry.this.id
    is_manual_connection           = false
    subresource_names              = ["registry"]
  }
}

resource "azurerm_private_dns_zone_group" "acr" {
  count               = var.create_private_endpoint && local.dns_zone_id != null ? 1 : 0
  name                = "${var.name}-pdzg"
  private_endpoint_id = azurerm_private_endpoint.acr[0].id

  private_dns_zone_configs {
    name              = "acr"
    private_dns_zone_id = local.dns_zone_id
  }
}

resource "azurerm_private_dns_zone_virtual_network_link" "acr" {
  count                 = var.create_private_endpoint && var.link_vnet_to_private_dns_zone ? 1 : 0
  name                  = "${var.name}-dnslink"
  resource_group_name   = var.private_dns_zone_resource_group_name
  private_dns_zone_name = var.private_dns_zone_name
  virtual_network_id    = local.vnet_id
  registration_enabled  = false
  tags                  = var.tags
}

