module "vm" {
  source   = "../../modules/linux-vm"
  for_each = var.servers

  name                    = each.key
  node_name               = var.node_name
  vm_id                   = each.value.vm_id
  template_vm_id          = var.template_vm_id
  cloud_init_interface    = var.cloud_init_interface
  cores                   = each.value.cores
  memory_mb               = each.value.memory_mb
  disk_size_gb            = each.value.disk_size_gb
  datastore_id            = var.datastore_id
  snippet_datastore_id    = var.snippet_datastore_id
  bridge                  = var.bridge
  vlan_id                 = each.value.vlan_id
  ipv4_address            = each.value.ipv4_address
  ipv4_gateway            = each.value.ipv4_gateway
  dns_servers             = each.value.dns_servers
  ansible_ssh_public_keys = var.ansible_ssh_public_keys
  tags                    = distinct(concat(["terraform"], each.value.groups))
}
