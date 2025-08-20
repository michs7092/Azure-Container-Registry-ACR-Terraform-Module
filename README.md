
# terraform-azurerm-acr

A reusable Terraform module that deploys an **Azure Container Registry (ACR)** with optional **Private Endpoint** and **Private DNS** integration. Supports optional **geo-replication** (Premium only). Includes runnable examples and CI for validation.

## Why this design?
- **Secure-by-default option**: can disable public network access and use a Private Endpoint with DNS.
- **Simple network rules**: allow/deny with optional IP allow-list.
- **Portable**: no org-private dependencies; pure first-party `azurerm` resources.
- **Runnable examples**: public and private variants to demonstrate usage.

## Prerequisites
- Terraform **>= 1.6**
- Provider `azurerm` **~> 4.x**
- Logged-in Azure CLI (`az login`) or a Service Principal via environment variables
- Appropriate permissions to create the resources in your subscription

## Usage

### Public ACR (Basic)
See [`examples/acr_public_basic`](examples/acr_public_basic).

```hcl
module "acr" {
  source              = "../../modules/acr"
  name                = "myuniquenameacr1234"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  sku                 = "Basic"
  admin_enabled       = false
  tags = {
    env = "dev"
  }
}
```

### Private ACR (Premium + Private Endpoint)
See [`examples/acr_private_premium`](examples/acr_private_premium).

```hcl
module "acr" {
  source                               = "../../modules/acr"
  name                                 = "myuniquenameacrpe1234"
  resource_group_name                  = azurerm_resource_group.acr_rg.name
  location                             = azurerm_resource_group.acr_rg.location
  sku                                  = "Premium"
  public_network_access_enabled        = false
  create_private_endpoint              = true
  private_endpoint_subnet_id           = azurerm_subnet.pe_subnet.id
  private_dns_zone_resource_group_name = azurerm_resource_group.dns_rg.name
  tags = {
    env = "prod"
  }
}
```

## Inputs
Key inputs (see `variables.tf` for full list):

- `name` (string, required): globally unique ACR name.
- `resource_group_name` (string, required)
- `location` (string, required)
- `sku` (string, default `"Standard"`): `Basic|Standard|Premium`. **Premium** required for geo-rep.
- `admin_enabled` (bool, default `false`)
- `public_network_access_enabled` (bool, default `true`)
- `network_rule_set` (object, optional): `{ default_action = "Deny"|"Allow", ip_rules = ["1.2.3.4/32", ...] }`
- `georeplication_locations` (list(string), default `[]`): Premium only.
- `create_private_endpoint` (bool, default `false`)
- `private_endpoint_subnet_id` (string, required if PE = true)
- `private_dns_zone_id` (string, optional): use existing zone instead of creating.
- `private_dns_zone_name` (string, default `privatelink.azurecr.io`)
- `private_dns_zone_resource_group_name` (string, required if PE = true)
- `link_vnet_to_private_dns_zone` (bool, default `true`)

## Outputs
- `acr_id`, `acr_name`, `login_server`, `sku`
- `private_endpoint_ip_addresses` (if PE enabled)
- `private_dns_zone_id` (if PE enabled)

## How to run (example)
```bash
cd examples/acr_public_basic
terraform init
terraform plan
terraform apply -auto-approve
# ...
terraform destroy -auto-approve
```

## Known limitations
- **Geo-replication** requires `sku = "Premium"` and the specified regions must support ACR replication.
- DNS: This module can create a `privatelink.azurecr.io` zone in a specified RG. In larger estates, you may prefer a central shared DNS RG; provide `private_dns_zone_id` instead.
- Admin credentials are not exposed by Terraform; prefer AAD auth for builds/pulls.
