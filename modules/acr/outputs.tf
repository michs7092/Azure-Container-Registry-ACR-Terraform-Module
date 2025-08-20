
output "acr_id" {
  description = "Resource ID of the ACR."
  value       = azurerm_container_registry.this.id
}

output "acr_name" {
  description = "Name of the ACR."
  value       = azurerm_container_registry.this.name
}

output "login_server" {
  description = "ACR login server (FQDN)."
  value       = azurerm_container_registry.this.login_server
}

output "sku" {
  description = "The SKU used for the ACR."
  value       = azurerm_container_registry.this.sku
}

output "private_endpoint_ip_addresses" {
  description = "Private IPs assigned to the Private Endpoint (if created)."
  value       = try(azurerm_private_endpoint.acr[0].custom_dns_configs[*].ip_addresses, null)
}

output "private_dns_zone_id" {
  description = "The Private DNS Zone ID used or created (if PE enabled)."
  value       = try(local.dns_zone_id, null)
}
