
variable "name" {
  description = "Name of the Azure Container Registry. Must be globally unique and 5-50 alphanumeric characters."
  type        = string

  validation {
    condition     = length(var.name) >= 5 && length(var.name) <= 50
    error_message = "ACR name must be between 5 and 50 characters."
  }
}

variable "resource_group_name" {
  description = "Resource group for the ACR and (optionally) the Private Endpoint."
  type        = string
}

variable "location" {
  description = "Azure region for the ACR (e.g., uksouth)."
  type        = string
}

variable "sku" {
  description = "ACR SKU: Basic, Standard, or Premium. Premium is required for geo-replication."
  type        = string
  default     = "Standard"

  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.sku)
    error_message = "SKU must be one of: Basic, Standard, Premium."
  }
}

variable "admin_enabled" {
  description = "Whether the admin user is enabled. Consider leaving disabled and using AAD auth."
  type        = bool
  default     = false
}

variable "public_network_access_enabled" {
  description = "Whether public network access is allowed. Set to false for private-only access."
  type        = bool
  default     = true
}

variable "network_rule_set" {
  description = "Optional network rules. Set default_action to Deny and provide ip_rules to allow specific IPs."
  type = object({
    default_action = string
    ip_rules       = optional(list(string))
  })
  default = null

  validation {
    condition     = var.network_rule_set == null || contains(["Allow", "Deny"], var.network_rule_set.default_action)
    error_message = "network_rule_set.default_action must be 'Allow' or 'Deny'."
  }
}

variable "georeplication_locations" {
  description = "List of Azure regions for geo-replication (Premium only). Leave empty to disable."
  type        = list(string)
  default     = []

  validation {
    condition     = length(var.georeplication_locations) == 0 || var.sku == "Premium"
    error_message = "Geo-replication requires SKU = Premium."
  }
}

variable "tags" {
  description = "Tags to apply to resources."
  type        = map(string)
  default     = {}
}

# ---------- Private Endpoint & DNS options ----------

variable "create_private_endpoint" {
  description = "Create a Private Endpoint for the ACR."
  type        = bool
  default     = false
}

variable "private_endpoint_subnet_id" {
  description = "Subnet ID to place the Private Endpoint in. Required if create_private_endpoint = true."
  type        = string
  default     = null

  validation {
    condition     = var.create_private_endpoint == false || (var.create_private_endpoint == true && var.private_endpoint_subnet_id != null && var.private_endpoint_subnet_id != "")
    error_message = "private_endpoint_subnet_id is required when create_private_endpoint = true."
  }
}

variable "create_private_dns_zone" {
  description = "Whether to create the Private DNS Zone if one is not provided."
  type        = bool
  default     = true
}

variable "private_dns_zone_id" {
  description = "Existing Private DNS Zone resource ID to use instead of creating one."
  type        = string
  default     = null
}

variable "private_dns_zone_name" {
  description = "Private DNS Zone name for ACR PE. Usually 'privatelink.azurecr.io'."
  type        = string
  default     = "privatelink.azurecr.io"
}

variable "private_dns_zone_resource_group_name" {
  description = "Resource group name to create or reference the Private DNS Zone."
  type        = string
  default     = null

  validation {
    condition     = var.create_private_endpoint == false || var.private_dns_zone_resource_group_name != null
    error_message = "private_dns_zone_resource_group_name must be set when create_private_endpoint = true."
  }
}

variable "link_vnet_to_private_dns_zone" {
  description = "Create a VNet link from the DNS zone to the VNet containing the PE subnet for name resolution."
  type        = bool
  default     = true
}
