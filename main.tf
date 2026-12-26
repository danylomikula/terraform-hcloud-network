resource "hcloud_network" "this" {
  count = var.create_network ? 1 : 0

  name                     = var.name
  ip_range                 = var.ip_range
  labels                   = var.labels
  delete_protection        = var.delete_protection
  expose_routes_to_vswitch = var.expose_routes_to_vswitch
}

data "hcloud_network" "existing_by_id" {
  count = var.create_network || var.existing_network_id == null ? 0 : 1
  id    = var.existing_network_id
}

data "hcloud_network" "existing_by_name" {
  count = var.create_network || var.existing_network_id != null || var.existing_network_name == null ? 0 : 1
  name  = var.existing_network_name
}

data "hcloud_network" "existing_by_selector" {
  count         = var.create_network || var.existing_network_id != null || var.existing_network_name != null || var.existing_network_selector == null ? 0 : 1
  with_selector = var.existing_network_selector
}

locals {
  # Only the attributes in use: the data source also has deprecated ones, and Terraform would warn about them.
  effective_network = one([
    for network in concat(
      hcloud_network.this,
      data.hcloud_network.existing_by_id,
      data.hcloud_network.existing_by_name,
      data.hcloud_network.existing_by_selector,
      ) : {
      id       = network.id
      name     = network.name
      ip_range = network.ip_range
      labels   = network.labels
    }
  ])
  network_id = local.effective_network.id
}

resource "hcloud_network_subnet" "this" {
  for_each = var.subnets

  network_id   = local.network_id
  type         = each.value.type
  network_zone = each.value.network_zone
  ip_range     = each.value.ip_range
  vswitch_id   = try(each.value.vswitch_id, null)
}

resource "hcloud_network_route" "this" {
  for_each = var.routes

  network_id  = local.network_id
  destination = each.value.destination
  gateway     = each.value.gateway
}
